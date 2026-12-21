package com.meonjaldan.couple.core.designsystem.components

import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.abs
import kotlin.math.sqrt

/** 셰이더와 공유하는 부위 번호. 원본 3D 메시의 정점 데이터에 들어 있다. */
internal object Character3DPart {
    const val HEAD = 1
    const val EAR = 4
    const val INNER_EAR = 5
    const val TAIL = 10
    const val PUPIL = 12
    const val NOSE = 13
    const val PILLOW = 15
    const val STAR = 16
    const val BLANKET = 17
}

/** 정점 버퍼 레이아웃: 위치(3) · 법선(3) · 부위, 음영, 보조 좌표 2개(4) */
internal const val VERTEX_FLOATS = 10

internal class Character3DMesh(
    val vertices: FloatArray,
    val indices: ShortArray,
) {
    fun index(position: Int): Int = indices[position].toInt() and 0xFFFF
}

/** `tools/scripts/pack-character-model.mjs`가 만드는 `model.bin`을 해석한 결과. */
internal class Character3DModel(
    val isCat: Boolean,
    val mesh: Character3DMesh,
    val clothSeed: FloatArray,
) {
    /** 털 한 올 = 정점 2개(뿌리, 끝) */
    val fur: FloatArray = growFur(mesh, FUR_DENSITY)

    companion object {
        private const val MAGIC = "KDCM"
        private const val VERSION = 1
        private const val HEADER_SIZE = 20
        private const val PACKED_VERTEX_SIZE = 12
        private const val FUR_DENSITY = 0.098

        /** 손상되었거나 지원하지 않는 파일이면 `null`. */
        fun parse(bytes: ByteArray): Character3DModel? {
            if (bytes.size < HEADER_SIZE || String(bytes, 0, 4, Charsets.US_ASCII) != MAGIC) return null
            val buffer = ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN)
            val meshSize = buffer.getInt(12)
            val clothSize = buffer.getInt(16)
            val isValid =
                buffer.getInt(4) == VERSION &&
                    meshSize >= 8 &&
                    clothSize == Character3DCloth.NODE_COUNT * 3 * 2 &&
                    bytes.size.toLong() == HEADER_SIZE.toLong() + meshSize + clothSize
            if (!isValid) return null

            val mesh = parseMesh(buffer, HEADER_SIZE, meshSize) ?: return null
            val clothOffset = HEADER_SIZE + meshSize
            return Character3DModel(
                isCat = buffer.getInt(8) == 1,
                mesh = mesh,
                clothSeed = FloatArray(clothSize / 2) { buffer.getShort(clothOffset + it * 2) / 32f },
            )
        }

        private fun parseMesh(
            buffer: ByteBuffer,
            offset: Int,
            size: Int,
        ): Character3DMesh? {
            val vertexCount = buffer.getInt(offset)
            val indexOffset = 8L + vertexCount.toLong() * PACKED_VERTEX_SIZE
            if (vertexCount <= 0 || indexOffset >= size || (size - indexOffset) % 6 != 0L) return null

            val vertices = FloatArray(vertexCount * VERTEX_FLOATS)
            var pupilRow = 0
            for (vertex in 0 until vertexCount) {
                val out = vertex * VERTEX_FLOATS
                val packed = offset + 8 + vertex * PACKED_VERTEX_SIZE
                for (axis in 0 until 3) {
                    vertices[out + axis] = buffer.getShort(packed + axis * 2) / 48f
                    vertices[out + 3 + axis] = buffer.get(packed + 6 + axis) / 127f
                }
                val part = buffer.get(packed + 9).toInt() and 0xFF
                vertices[out + 6] = part.toFloat()
                vertices[out + 7] = (buffer.get(packed + 10).toInt() and 0xFF) / 255f
                if (part == Character3DPart.PUPIL) {
                    // 눈동자는 9행 띠 메시라서 행 위치(0~1)를 셰이더에 넘긴다.
                    vertices[out + 8] = (pupilRow % 9) / 8f
                    pupilRow += 1
                }
            }

            val start = offset + indexOffset.toInt()
            val indices = ShortArray((size - indexOffset.toInt()) / 2) { buffer.getShort(start + it * 2) }
            if (indices.any { (it.toInt() and 0xFFFF) >= vertexCount }) return null
            return Character3DMesh(vertices, indices)
        }

        /** 삼각형 넓이에 비례해 털을 심는다. 시드가 고정돼 있어 결과는 항상 같다. */
        fun growFur(
            mesh: Character3DMesh,
            density: Double,
        ): FloatArray {
            var seed = 7366

            fun random(): Double {
                seed = 1_664_525 * seed + 1_013_904_223
                return (seed.toLong() and 0xFFFFFFFFL) / 4_294_967_296.0
            }

            val vertices = mesh.vertices
            var fur = FloatArray(1 shl 16)
            var size = 0
            for (triangle in mesh.indices.indices step 3) {
                val a = mesh.index(triangle) * VERTEX_FLOATS
                val b = mesh.index(triangle + 1) * VERTEX_FLOATS
                val c = mesh.index(triangle + 2) * VERTEX_FLOATS
                val part = vertices[a + 6].toInt()
                if (!hasFur(part)) continue

                repeat((triangleArea(vertices, a, b, c) * density + random()).toInt()) {
                    var s = random()
                    var t = random()
                    if (s + t > 1) {
                        s = 1 - s
                        t = 1 - t
                    }
                    if (size + VERTEX_FLOATS * 2 > fur.size) fur = fur.copyOf(fur.size * 2)
                    val root = size
                    for (field in 0 until 8) {
                        fur[root + field] =
                            (vertices[a + field] * (1 - s - t) + vertices[b + field] * s + vertices[c + field] * t)
                                .toFloat()
                    }
                    if (part == Character3DPart.HEAD && isEyeArea(fur[root], fur[root + 1], fur[root + 2])) {
                        return@repeat
                    }

                    val length = furLength(part) * (0.33 + random() * 0.64 + random() * 0.16)
                    fur[root + 6] = part.toFloat()
                    fur[root + 8] = random().toFloat()
                    fur[root + 9] = 0f
                    val tip = root + VERTEX_FLOATS
                    fur.copyInto(fur, tip, root, tip)
                    for (axis in 0 until 3) {
                        val droop = if (axis == 2) 0.17 else 0.0
                        fur[tip + axis] += (length * (fur[root + 3 + axis] + (random() - 0.5) * 1.16 - droop)).toFloat()
                    }
                    fur[tip + 9] = 1f
                    size += VERTEX_FLOATS * 2
                }
            }
            return fur.copyOf(size)
        }

        private fun triangleArea(
            v: FloatArray,
            a: Int,
            b: Int,
            c: Int,
        ): Double {
            val x = v[b].toDouble() - v[a]
            val y = v[b + 1].toDouble() - v[a + 1]
            val z = v[b + 2].toDouble() - v[a + 2]
            val u = v[c].toDouble() - v[a]
            val w = v[c + 1].toDouble() - v[a + 1]
            val q = v[c + 2].toDouble() - v[a + 2]
            val nx = y * q - z * w
            val ny = z * u - x * q
            val nz = x * w - y * u
            return sqrt(nx * nx + ny * ny + nz * nz) * 0.5
        }

        private fun hasFur(part: Int): Boolean =
            when (part) {
                2, 9, Character3DPart.INNER_EAR, in 11..13 -> false
                else -> true
            }

        private fun furLength(part: Int): Double =
            when (part) {
                Character3DPart.EAR -> 3.8
                3, 14 -> 1.8
                Character3DPart.PILLOW -> 2.6
                else -> 3.1
            }

        private fun isEyeArea(
            x: Float,
            y: Float,
            z: Float,
        ): Boolean = y < 0 && abs(abs(x) - 58) < 41 && abs(z - 318) < 16
    }
}
