package com.meonjaldan.couple.core.designsystem.components

import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.sin
import kotlin.math.sqrt

/** 담요 시뮬레이션 격자를 2배로 부드럽게 나눠 두께가 있는 메시로 만든다. */
internal class Character3DBlanketMesh(
    cloth: Character3DCloth,
) {
    /** 가장자리 한 점과, 두께 방향을 계산할 안쪽 이웃의 간격. */
    private class Edge(
        val vertex: Int,
        val inward: Int,
    )

    val mesh: Character3DMesh
    private val edges = makeEdges()
    private var surface = FloatArray(COUNT * 3)
    private var scratch = FloatArray(COUNT * 3)

    /** 몸에 맞춰 누르기 전의 두께 메시(위치·법선). */
    private val shell: FloatArray

    init {
        val vertices = FloatArray((COUNT * 2 + edges.size * 4) * VERTEX_FLOATS)
        for (vertex in 0 until COUNT * 2) setProps(vertices, vertex, vertex % COUNT)
        edges.forEachIndexed { order, edge ->
            for (layer in 0 until 4) setProps(vertices, COUNT * 2 + order * 4 + layer, edge.vertex)
        }
        shell = vertices.copyOf()
        mesh = Character3DMesh(vertices, makeIndices())
        update(cloth)
    }

    fun update(cloth: Character3DCloth) {
        subdivide(cloth.positions)
        smooth()
        buildShell()
        buildHem()
        fitToBody()
    }

    // region 토폴로지

    private fun setProps(
        vertices: FloatArray,
        vertex: Int,
        point: Int,
    ) {
        val out = vertex * VERTEX_FLOATS
        vertices[out + 6] = Character3DPart.BLANKET.toFloat()
        vertices[out + 7] = 1f
        vertices[out + 8] = point % COLUMNS * 8.2f + 39
        vertices[out + 9] = point / COLUMNS * 5.97f
    }

    private fun makeEdges(): List<Edge> =
        (0 until COLUMNS).map { Edge(it, COLUMNS) } +
            (1 until ROWS).map { Edge(it * COLUMNS + COLUMNS - 1, -1) } +
            (COLUMNS - 2 downTo 0).map { Edge((ROWS - 1) * COLUMNS + it, -COLUMNS) } +
            (ROWS - 2 downTo 1).map { Edge(it * COLUMNS, 1) }

    private fun makeIndices(): ShortArray {
        val indices = ArrayList<Short>()

        fun add(vararg vertices: Int) = vertices.forEach { indices.add(it.toShort()) }

        for (row in 1 until ROWS) {
            for (column in 1 until COLUMNS) {
                val outer = row * COLUMNS + column
                // 안쪽 면은 목둘레와 밑단 근처만 보인다.
                val sides = if (row <= 7 || row > 58) 2 else 1
                for (side in 0 until sides) {
                    val vertex = outer + side * COUNT
                    add(vertex - COLUMNS - 1, vertex - COLUMNS, vertex)
                    add(vertex - COLUMNS - 1, vertex, vertex - 1)
                }
            }
        }

        fun hemVertex(
            order: Int,
            layer: Int,
        ): Int =
            when (layer) {
                0 -> edges[order].vertex
                5 -> COUNT + edges[order].vertex
                else -> COUNT * 2 + 4 * order + layer - 1
            }
        for (order in edges.indices) {
            val next = (order + 1) % edges.size
            for (layer in 0 until 5) {
                add(hemVertex(order, layer), hemVertex(next, layer), hemVertex(next, layer + 1))
                add(hemVertex(order, layer), hemVertex(next, layer + 1), hemVertex(order, layer + 1))
            }
        }
        return indices.toShortArray()
    }

    // endregion

    // region 갱신

    /** 4점 보간으로 격자를 가로·세로 2배로 늘린다. */
    private fun subdivide(nodes: FloatArray) {
        val out = surface
        val nodeStride = Character3DCloth.COLUMNS * 3
        for (row in 0 until ROWS step 2) {
            for (column in 0 until COLUMNS step 2) {
                for (axis in 0 until 3) {
                    val from = row / 2 * nodeStride + column / 2 * 3 + axis
                    val to = row * STRIDE + column * 3 + axis
                    out[to] = nodes[from]
                    if (column == COLUMNS - 1) continue
                    val before = nodes[if (column > 0) from - 3 else from]
                    val after = nodes[if (column < COLUMNS - 3) from + 6 else from + 3]
                    out[to + 3] = (9 * nodes[from] + 9 * nodes[from + 3] - before - after) / 16
                }
            }
        }
        for (row in 1 until ROWS step 2) {
            for (i in row * STRIDE until (row + 1) * STRIDE) {
                val before = out[if (row > 1) i - 3 * STRIDE else i - STRIDE]
                val after = out[if (row < ROWS - 2) i + 3 * STRIDE else i + STRIDE]
                out[i] = (9 * out[i - STRIDE] + 9 * out[i + STRIDE] - before - after) / 16
            }
        }
    }

    private fun smooth() {
        repeat(3) {
            val source = surface
            val out = scratch
            for (row in 0 until ROWS) {
                for (column in 0 until COLUMNS) {
                    val start = row * STRIDE + column * 3
                    for (i in start until start + 3) {
                        val left = source[if (column > 0) i - 3 else i]
                        val right = source[if (column < COLUMNS - 1) i + 3 else i]
                        val up = source[if (row > 0) i - STRIDE else i]
                        val down = source[if (row < ROWS - 1) i + STRIDE else i]
                        out[i] = 0.48f * source[i] + 0.13f * (left + right + up + down)
                    }
                }
            }
            surface = out
            scratch = source
        }
        // 한 바퀴 돈 이음새를 붙인다.
        for (row in 0 until ROWS) {
            val first = row * STRIDE
            val last = first + STRIDE - 3
            for (axis in 0 until 3) {
                val middle = (surface[first + axis] + surface[last + axis]) * 0.5f
                surface[first + axis] = middle
                surface[last + axis] = middle
            }
        }
    }

    private fun buildShell() {
        val points = surface
        for (row in 0 until ROWS) {
            val width = thickness(row)
            for (column in 0 until COLUMNS) {
                val vertex = row * COLUMNS + column
                val i = vertex * 3
                val left = if (column > 0) i - 3 else i + STRIDE - 6
                val right = if (column < COLUMNS - 1) i + 3 else i - STRIDE + 6
                val up = if (row > 0) i - STRIDE else i
                val down = if (row < ROWS - 1) i + STRIDE else i
                val ax = points[right] - points[left]
                val ay = points[right + 1] - points[left + 1]
                val az = points[right + 2] - points[left + 2]
                val bx = points[down] - points[up]
                val by = points[down + 1] - points[up + 1]
                val bz = points[down + 2] - points[up + 2]
                val nx = ay * bz - az * by
                val ny = az * bx - ax * bz
                val nz = ax * by - ay * bx
                val scale = 1 / sqrt(nx * nx + ny * ny + nz * nz + 0.00001f)
                for (side in 0 until 2) {
                    val out = VERTEX_FLOATS * (vertex + side * COUNT)
                    val signed = if (side == 1) scale else -scale
                    shell[out] = points[i] + nx * signed * width
                    shell[out + 1] = points[i + 1] + ny * signed * width
                    shell[out + 2] = max(1f, points[i + 2] + nz * signed * width - 2)
                    shell[out + 3] = nx * signed
                    shell[out + 4] = ny * signed
                    shell[out + 5] = nz * signed
                }
            }
        }
    }

    /** 바깥면과 안쪽면을 둥근 단면으로 잇는다. */
    private fun buildHem() {
        edges.forEachIndexed { order, edge ->
            val width = if (abs(edge.inward) == 1) 0f else thickness(edge.vertex / COLUMNS)
            val from = edge.vertex * 3
            val inner = (edge.vertex + edge.inward) * 3
            val x = surface[from] - surface[inner]
            val y = surface[from + 1] - surface[inner + 1]
            val z = surface[from + 2] - surface[inner + 2]
            val scale = 1 / sqrt(x * x + y * y + z * z + 0.001f)
            for (layer in 0 until 4) {
                val out = VERTEX_FLOATS * (COUNT * 2 + order * 4 + layer)
                val angle = (layer + 1) * PI.toFloat() / 5
                for (axis in 0 until 3) {
                    val normal =
                        cos(angle) * shell[edge.vertex * VERTEX_FLOATS + 3 + axis] +
                            sin(angle) * scale * (surface[from + axis] - surface[inner + axis])
                    shell[out + 3 + axis] = normal
                    shell[out + axis] = surface[from + axis] + normal * width
                }
                shell[out + 2] = max(1f, shell[out + 2])
            }
        }
    }

    /** 앞판은 베개와 발 뒤로 밀어 넣고, 목둘레는 턱 밑으로 모은다. */
    private fun fitToBody() {
        val out = mesh.vertices
        for (i in out.indices step VERTEX_FLOATS) {
            val x = shell[i]
            val y = shell[i + 1]
            val z = shell[i + 2]
            var outY = y
            var outZ = z
            if (y < 0) {
                val side = abs(x)
                val tuck = (1 - smoothstep(139f, 201f, side)) * (1 - smoothstep(148f, 225f, z))
                outY += max(0f, -y - 118) * tuck
                outZ += smoothstep(178f, 218f, z) * (13 - 5 * smoothstep(90f, 150f, side)) *
                    (1 - smoothstep(-150f, -65f, y))
            }
            val crown = smoothstep(165f, 213f, z) * smoothstep(-139f, 15f, y)
            out[i] = x * (1 - 0.141f * crown)
            out[i + 1] = outY * (1 - 0.194f * crown)
            out[i + 2] = max(0.35f, outZ + 25 * crown - 9 * (1 - smoothstep(12f, 42f, z)))
            shell.copyInto(out, i + 3, i + 3, i + 6)
        }
    }

    // endregion

    private companion object {
        const val COLUMNS = 161
        const val ROWS = 63
        const val COUNT = COLUMNS * ROWS
        const val STRIDE = COLUMNS * 3

        fun thickness(row: Int): Float {
            val collar = max(0f, 1 - row / 7f)
            val hem = max(0f, 1 - (ROWS - 1 - row) / 4f)
            return 6.45f * collar * collar + 3.5f * hem * hem
        }

        fun smoothstep(
            low: Float,
            high: Float,
            x: Float,
        ): Float {
            val t = ((x - low) / (high - low)).coerceIn(0f, 1f)
            return t * t * (3 - 2 * t)
        }
    }
}
