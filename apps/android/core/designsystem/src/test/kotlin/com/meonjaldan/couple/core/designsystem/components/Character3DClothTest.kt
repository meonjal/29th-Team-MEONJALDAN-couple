package com.meonjaldan.couple.core.designsystem.components

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.sin

/** 기대값은 원본 뷰어(JS)를 같은 입력으로 돌려 얻었다. iOS 테스트도 같은 값을 쓴다. */
class Character3DClothTest {
    private val node = 20 * Character3DCloth.COLUMNS + 18

    private fun makeCloth(): Character3DCloth {
        val seed =
            (0 until Character3DCloth.ROWS).flatMap { row ->
                (0 until Character3DCloth.COLUMNS).flatMap { column ->
                    val angle = 2 * PI * column / 80
                    val radius = 170.0 + 4 * row
                    listOf(radius * sin(angle), -radius * cos(angle), 232.0 - 7 * row)
                        .map { (floor(it * 32 + 0.5) / 32).toFloat() }
                }
            }
        return Character3DCloth(seed.toFloatArray(), isCat = false)
    }

    private fun Character3DCloth.nodePosition() = positions.copyOfRange(node * 3, node * 3 + 3)

    @Test
    fun `담요를 당겼다 놓으면 원본과 같은 궤적으로 가라앉는다`() {
        val cloth = makeCloth()
        assertArrayEquals(floatArrayOf(246.935f, -39.111f, 92f), cloth.nodePosition(), 0.01f)

        assertTrue(cloth.grab(node))
        cloth.move(outward = 60f, upward = 40f)
        repeat(30) { cloth.step() }
        assertArrayEquals(floatArrayOf(313.58f, -49.666f, 131.73f), cloth.nodePosition(), 0.5f)

        cloth.drop()
        var steps = 0
        while (cloth.isBusy && steps < 400) {
            cloth.step()
            steps += 1
        }
        assertEquals(123, steps)
        assertArrayEquals(floatArrayOf(236.889f, -37.519f, 75.459f), cloth.nodePosition(), 1f)
    }

    @Test
    fun `고정된 목둘레는 잡을 수 없다`() {
        val cloth = makeCloth()
        assertFalse(cloth.grab(40))
        assertFalse(cloth.isBusy)
    }

    @Test
    fun `담요 메시는 원본과 같은 정점을 만든다`() {
        val mesh = Character3DBlanketMesh(makeCloth()).mesh
        assertEquals(22062 * VERTEX_FLOATS, mesh.vertices.size)
        assertEquals(83400, mesh.indices.size)

        fun vertex(index: Int) = mesh.vertices.copyOfRange(index * VERTEX_FLOATS, (index + 1) * VERTEX_FLOATS)
        assertArrayEquals(
            floatArrayOf(80.268f, -118f, 121.469f, 0.301f, -0.814f, 0.496f, 17f, 1f, 112.8f, 185.07f),
            vertex(5000),
            0.01f,
        )
        assertArrayEquals(
            floatArrayOf(0f, -134.052f, 169f, 0.951f, 0.243f, -0.153f, 17f, 1f, 1351f, 107.46f),
            vertex(21000),
            0.01f,
        )
    }
}
