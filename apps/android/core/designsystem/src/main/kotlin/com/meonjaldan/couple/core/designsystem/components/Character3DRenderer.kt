package com.meonjaldan.couple.core.designsystem.components

import android.opengl.GLES30
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * `Character3DScene`을 OpenGL ES 3.0으로 그린다. 그림자 → 몸·담요 → 털 순서로 겹친다.
 * GL 컨텍스트가 연결된 스레드에서만 쓴다. GL 자원은 컨텍스트가 사라질 때 함께 해제된다.
 */
internal class Character3DRenderer(
    private val scene: Character3DScene,
) {
    private class Program(
        vertexSource: String,
        fragmentSource: String,
    ) {
        val id: Int = GLES30.glCreateProgram()
        private val locations = HashMap<String, Int>()

        init {
            val shaders =
                listOf(
                    compile(GLES30.GL_VERTEX_SHADER, vertexSource),
                    compile(GLES30.GL_FRAGMENT_SHADER, fragmentSource),
                )
            shaders.forEach { GLES30.glAttachShader(id, it) }
            GLES30.glLinkProgram(id)
            shaders.forEach(GLES30::glDeleteShader)
            val status = IntArray(1)
            GLES30.glGetProgramiv(id, GLES30.GL_LINK_STATUS, status, 0)
            check(status[0] != 0) { GLES30.glGetProgramInfoLog(id) }
        }

        fun location(name: String): Int = locations.getOrPut(name) { GLES30.glGetUniformLocation(id, name) }

        private fun compile(
            type: Int,
            source: String,
        ): Int {
            val shader = GLES30.glCreateShader(type)
            GLES30.glShaderSource(shader, source)
            GLES30.glCompileShader(shader)
            val status = IntArray(1)
            GLES30.glGetShaderiv(shader, GLES30.GL_COMPILE_STATUS, status, 0)
            check(status[0] != 0) { GLES30.glGetShaderInfoLog(shader) }
            return shader
        }
    }

    /** 정점 배열과 (있다면) 인덱스를 GPU에 올린 것. */
    private class Geometry(
        vertices: FloatArray,
        indices: ShortArray?,
        usage: Int,
    ) {
        private val vertexArray = IntArray(1).also { GLES30.glGenVertexArrays(1, it, 0) }[0]
        private val buffers = IntArray(2).also { GLES30.glGenBuffers(2, it, 0) }
        private val staging =
            ByteBuffer.allocateDirect(vertices.size * Float.SIZE_BYTES).order(ByteOrder.nativeOrder()).asFloatBuffer()
        private val count = indices?.size ?: (vertices.size / VERTEX_FLOATS)

        init {
            staging.put(vertices).rewind()
            GLES30.glBindVertexArray(vertexArray)
            GLES30.glBindBuffer(GLES30.GL_ARRAY_BUFFER, buffers[0])
            GLES30.glBufferData(GLES30.GL_ARRAY_BUFFER, vertices.size * Float.SIZE_BYTES, staging, usage)
            val stride = VERTEX_FLOATS * Float.SIZE_BYTES
            for ((attribute, size) in listOf(3, 3, 4).withIndex()) {
                val offset = attribute * 3 * Float.SIZE_BYTES
                GLES30.glVertexAttribPointer(attribute, size, GLES30.GL_FLOAT, false, stride, offset)
                GLES30.glEnableVertexAttribArray(attribute)
            }
            if (indices != null) {
                val size = indices.size * Short.SIZE_BYTES
                val data = ByteBuffer.allocateDirect(size).order(ByteOrder.nativeOrder()).asShortBuffer()
                data.put(indices).rewind()
                GLES30.glBindBuffer(GLES30.GL_ELEMENT_ARRAY_BUFFER, buffers[1])
                GLES30.glBufferData(GLES30.GL_ELEMENT_ARRAY_BUFFER, size, data, GLES30.GL_STATIC_DRAW)
            }
        }

        fun update(vertices: FloatArray) {
            staging.put(vertices).rewind()
            GLES30.glBindBuffer(GLES30.GL_ARRAY_BUFFER, buffers[0])
            GLES30.glBufferSubData(GLES30.GL_ARRAY_BUFFER, 0, vertices.size * Float.SIZE_BYTES, staging)
        }

        fun drawTriangles() {
            GLES30.glBindVertexArray(vertexArray)
            GLES30.glDrawElements(GLES30.GL_TRIANGLES, count, GLES30.GL_UNSIGNED_SHORT, 0)
        }

        fun drawLines() {
            GLES30.glBindVertexArray(vertexArray)
            GLES30.glDrawArrays(GLES30.GL_LINES, 0, count)
        }
    }

    private val character = Program(Character3DShaders.CHARACTER_VERTEX, Character3DShaders.CHARACTER_FRAGMENT)
    private val ground = Program(Character3DShaders.GROUND_VERTEX, Character3DShaders.GROUND_FRAGMENT)
    private val body = Geometry(scene.model.mesh.vertices, scene.model.mesh.indices, GLES30.GL_STATIC_DRAW)
    private val blanket = Geometry(scene.blanketMesh.vertices, scene.blanketMesh.indices, GLES30.GL_DYNAMIC_DRAW)
    private val fur = Geometry(scene.model.fur, null, GLES30.GL_STATIC_DRAW)

    fun updateBlanket() = blanket.update(scene.blanketMesh.vertices)

    fun draw(
        width: Int,
        height: Int,
    ) {
        val camera = scene.camera
        GLES30.glViewport(0, 0, width, height)
        GLES30.glDepthMask(true)
        GLES30.glClearColor(0f, 0f, 0f, 0f)
        GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT or GLES30.GL_DEPTH_BUFFER_BIT)
        // 결과는 미리 곱한 알파로 남아 투명 배경 위에 그대로 합성된다.
        GLES30.glBlendFuncSeparate(
            GLES30.GL_SRC_ALPHA,
            GLES30.GL_ONE_MINUS_SRC_ALPHA,
            GLES30.GL_ONE,
            GLES30.GL_ONE_MINUS_SRC_ALPHA,
        )

        GLES30.glEnable(GLES30.GL_BLEND)
        GLES30.glDisable(GLES30.GL_DEPTH_TEST)
        if (camera.eye[2] >= 0) {
            GLES30.glBindVertexArray(0)
            use(ground, camera)
            GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 6)
        }

        GLES30.glDisable(GLES30.GL_BLEND)
        GLES30.glEnable(GLES30.GL_DEPTH_TEST)
        GLES30.glDepthFunc(GLES30.GL_LEQUAL)
        use(character, camera)
        setPose()
        GLES30.glUniform1i(character.location("hair"), 0)
        body.drawTriangles()
        blanket.drawTriangles()

        GLES30.glEnable(GLES30.GL_BLEND)
        GLES30.glDepthMask(false)
        GLES30.glUniform1i(character.location("hair"), 1)
        fur.drawLines()
    }

    private fun use(
        program: Program,
        camera: Character3DScene.Camera,
    ) {
        GLES30.glUseProgram(program.id)
        GLES30.glUniform3fv(program.location("rightV"), 1, camera.right, 0)
        GLES30.glUniform3fv(program.location("upV"), 1, camera.up, 0)
        GLES30.glUniform3fv(program.location("eyeV"), 1, camera.eye, 0)
        GLES30.glUniform1f(program.location("span"), camera.span)
        GLES30.glUniform1f(program.location("cat"), if (scene.model.isCat) 1f else 0f)
    }

    private fun setPose() {
        GLES30.glUniform4f(
            character.location("press"),
            scene.pressX,
            scene.pressZ,
            scene.pillow.value,
            scene.crossEye,
        )
        GLES30.glUniform2f(character.location("ear"), scene.ears[0].value, scene.ears[1].value)
        GLES30.glUniform1f(character.location("tail"), scene.tail.value)
        GLES30.glUniform2f(character.location("gaze"), scene.gazeX, scene.gazeZ)
    }
}
