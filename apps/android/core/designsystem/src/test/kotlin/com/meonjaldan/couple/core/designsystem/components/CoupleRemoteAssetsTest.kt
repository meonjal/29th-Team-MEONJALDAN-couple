package com.meonjaldan.couple.core.designsystem.components

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class CoupleRemoteAssetsTest {
    @Test
    fun `캐릭터 키를 기본 R2 CDN 경로로 해석한다`() {
        assertEquals(
            "https://kongdak-cdn.meonjal.app/characters/bunny/avatar.png",
            CoupleRemoteAssets.resolveUrl("character_me"),
        )
        assertEquals(
            "https://kongdak-cdn.meonjal.app/characters/cat/avatar.png",
            CoupleRemoteAssets.resolveUrl("character_partner"),
        )
        assertEquals(
            "https://kongdak-cdn.meonjal.app/characters/bunny/model-v1.bin",
            CoupleRemoteAssets.resolveModelUrl("character_me"),
        )
        assertEquals(
            "https://kongdak-cdn.meonjal.app/characters/cat/model-v1.bin",
            CoupleRemoteAssets.resolveModelUrl("character_partner"),
        )
    }

    @Test
    fun `상대 경로와 커스텀 베이스 URL의 슬래시를 정규화한다`() {
        assertEquals(
            "https://cdn.example.com/characters/bunny/v2/avatar.png",
            CoupleRemoteAssets.resolveUrl(
                assetKey = "/characters/bunny/v2/avatar.png/",
                baseUrl = "https://cdn.example.com/",
            ),
        )
    }

    @Test
    fun `빈 문자열과 슬래시만 있는 입력은 null을 반환한다`() {
        assertNull(CoupleRemoteAssets.resolveUrl(""))
        assertNull(CoupleRemoteAssets.resolveUrl("   "))
        assertNull(CoupleRemoteAssets.resolveUrl("///"))
    }

    @Test
    fun `절대 URL은 허용된 호스트의 HTTPS만 통과시킨다`() {
        assertEquals(
            "https://kongdak-cdn.meonjal.app/items/hat.png",
            CoupleRemoteAssets.resolveUrl("https://kongdak-cdn.meonjal.app/items/hat.png"),
        )
        assertNull(CoupleRemoteAssets.resolveUrl("http://kongdak-cdn.meonjal.app/items/hat.png"))
        assertNull(CoupleRemoteAssets.resolveUrl("https://evil.example.com/items/hat.png"))
    }
}
