package com.meonjaldan.couple.core.designsystem.components

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.ByteBuffer
import java.nio.ByteOrder

class Character3DModelTest {
    /** 한 변 40인 삼각형 하나로 된 모델 파일. */
    private fun file(
        part: Int = 1,
        isCat: Boolean = false,
        version: Int = 1,
    ): ByteArray {
        val meshSize = 8 + 3 * 12 + 3 * 2
        val clothSize = Character3DCloth.NODE_COUNT * 6
        val buffer = ByteBuffer.allocate(20 + meshSize + clothSize).order(ByteOrder.LITTLE_ENDIAN)
        buffer.put("KDCM".toByteArray())
        listOf(version, if (isCat) 1 else 0, meshSize, clothSize, 3, 3).forEach(buffer::putInt)
        for (point in listOf(listOf(0, 0, 0), listOf(40, 0, 0), listOf(0, 0, 40))) {
            point.forEach { buffer.putShort((it * 48).toShort()) }
            listOf(0, -127, 0, part, 128, 0).forEach { buffer.put(it.toByte()) }
        }
        (0..2).forEach { buffer.putShort(it.toShort()) }
        return buffer.array()
    }

    @Test
    fun `모델 파일을 정점과 담요로 해석한다`() {
        val model = Character3DModel.parse(file(part = 11, isCat = true))
        assertNotNull(model)
        assertTrue(model!!.isCat)
        assertArrayEquals(shortArrayOf(0, 1, 2), model.mesh.indices)
        assertArrayEquals(
            floatArrayOf(40f, 0f, 0f, 0f, -1f, 0f, 11f, 128 / 255f),
            model.mesh.vertices.copyOfRange(10, 18),
            0f,
        )
        assertEquals("눈 흰자에는 털이 없다", 0, model.fur.size)
    }

    @Test
    fun `손상되었거나 모르는 버전의 파일은 거부한다`() {
        assertNull(Character3DModel.parse("KDCM".toByteArray()))
        assertNull(Character3DModel.parse(file().dropLast(1).toByteArray()))
        assertNull(Character3DModel.parse(file(version = 2)))
    }

    /** 기대값은 원본 뷰어(JS)를 같은 입력으로 돌려 얻었다. */
    @Test
    fun `털은 원본과 같은 위치에 심는다`() {
        val vertices =
            floatArrayOf(0f, 0f, 0f, 0f, -1f, 0f, 1f, 0.5f, 0f, 0f) +
                floatArrayOf(40f, 0f, 0f, 0f, -1f, 0f, 1f, 0.5f, 0f, 0f) +
                floatArrayOf(0f, 0f, 40f, 0f, -1f, 0f, 1f, 1f, 0f, 0f)
        val fur = Character3DModel.growFur(Character3DMesh(vertices, shortArrayOf(0, 1, 2)), 0.098)
        assertEquals(78, fur.size / 20)
        assertArrayEquals(
            floatArrayOf(16.10004f, 0f, 15.22671f, 0f, -1f, 0f, 1f, 0.69033f, 0.26005f, 0f) +
                floatArrayOf(15.78688f, -3.05054f, 15.35631f),
            fur.copyOf(13),
            0.0001f,
        )
    }
}
