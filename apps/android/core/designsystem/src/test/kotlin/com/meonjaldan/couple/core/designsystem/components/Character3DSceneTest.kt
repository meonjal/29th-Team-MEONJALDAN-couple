package com.meonjaldan.couple.core.designsystem.components

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.abs

class Character3DSceneTest {
    /** 화면 가운데를 덮는 삼각형 하나가 `part`인 씬. */
    private fun makeScene(part: Int): Character3DScene {
        val vertices =
            listOf(-300f to 100f, 300f to 100f, 0f to 700f)
                .flatMap { (x, z) -> listOf(x, -400f, z, 0f, -1f, 0f, part.toFloat(), 1f, 0f, 0f) }
                .toFloatArray()
        return Character3DScene(
            Character3DModel(
                isCat = false,
                mesh = Character3DMesh(vertices, shortArrayOf(0, 1, 2)),
                clothSeed = FloatArray(Character3DCloth.NODE_COUNT * 3),
            ),
        )
    }

    private fun Character3DScene.run(seconds: Float): Boolean {
        var running = true
        repeat((seconds * 60).toInt()) { running = advance(1f / 60).needsNextFrame }
        return running
    }

    @Test
    fun `귀를 톡 치면 흔들렸다가 제자리로 돌아온다`() {
        val scene = makeScene(Character3DPart.EAR)
        scene.touchBegan(0.52f, 0.5f)
        scene.touchEnded()
        scene.run(0.05f)
        assertTrue(scene.ears[1].value < -0.05f)
        assertEquals(0f, scene.ears[0].value, 0f)

        assertFalse("멈추면 다음 프레임을 요청하지 않는다", scene.run(4f))
        assertEquals(0f, scene.ears[1].value, 0f)
    }

    @Test
    fun `귀를 당기면 손을 뗄 때까지 휘어 있다`() {
        val scene = makeScene(Character3DPart.EAR)
        scene.touchBegan(0.52f, 0.5f)
        scene.touchMoved(0.7f, 0.5f)
        scene.run(1f)
        assertEquals(-0.27f, scene.ears[1].value, 0.01f)

        scene.touchEnded()
        scene.run(4f)
        assertEquals(0f, scene.ears[1].value, 0f)
    }

    @Test
    fun `베개는 짧게 눌러도 눌린 모습을 보여준 뒤 돌아온다`() {
        val scene = makeScene(Character3DPart.PILLOW)
        scene.touchBegan(0.5f, 0.5f)
        scene.touchEnded()
        scene.run(0.12f)
        assertTrue(scene.pillow.value > 0.3f)

        assertFalse(scene.run(4f))
        assertEquals(0f, scene.pillow.value, 0f)
    }

    @Test
    fun `코를 누르면 눈이 몰렸다가 풀린다`() {
        val scene = makeScene(Character3DPart.NOSE)
        scene.touchBegan(0.5f, 0.5f)
        scene.touchEnded()
        scene.run(0.5f)
        assertTrue(scene.crossEye > 0.9f)
        assertFalse(scene.run(4f))
        assertTrue(scene.crossEye < 0.01f)
    }

    @Test
    fun `몸통을 드래그하면 눈만 따라가고 다른 부위는 움직이지 않는다`() {
        val scene = makeScene(part = 2)
        scene.touchBegan(0.5f, 0.5f)
        scene.touchMoved(0.8f, 0.5f)
        scene.run(1f)
        assertTrue(scene.gazeX > 5f)
        assertTrue(scene.ears.all { it.value == 0f })
        assertEquals(0f, scene.pillow.value, 0f)

        scene.touchEnded()
        assertFalse(scene.run(4f))
        assertTrue(abs(scene.gazeX) < 0.02f)
    }
}
