import DesignSystem
import Foundation
import Testing

struct CoupleRemoteAssetsTests {
  @Test func 캐릭터_키를_기본_R2_CDN_경로로_해석한다() {
    #expect(
      CoupleRemoteAssets.url(for: "character_me")?.absoluteString
        == "https://kongdak-cdn.meonjal.app/characters/bunny/avatar.png"
    )
    #expect(
      CoupleRemoteAssets.url(for: "character_partner")?.absoluteString
        == "https://kongdak-cdn.meonjal.app/characters/cat/avatar.png"
    )
    #expect(
      CoupleRemoteAssets.modelUrl(for: "character_me")?.absoluteString
        == "https://kongdak-cdn.meonjal.app/characters/bunny/model-v1.bin"
    )
    #expect(
      CoupleRemoteAssets.modelUrl(for: "character_partner")?.absoluteString
        == "https://kongdak-cdn.meonjal.app/characters/cat/model-v1.bin"
    )
  }

  @Test func 상대_경로와_커스텀_베이스_URL의_슬래시를_정규화한다() {
    #expect(
      CoupleRemoteAssets.url(
        for: "/characters/bunny/v2/avatar.png/",
        baseURL: "https://cdn.example.com/"
      )?.absoluteString == "https://cdn.example.com/characters/bunny/v2/avatar.png"
    )
  }

  @Test func 빈_문자열과_슬래시만_있는_입력은_nil을_반환한다() {
    #expect(CoupleRemoteAssets.url(for: "") == nil)
    #expect(CoupleRemoteAssets.url(for: "   ") == nil)
    #expect(CoupleRemoteAssets.url(for: "///") == nil)
  }

  @Test func 절대_URL은_허용된_호스트의_HTTPS만_통과시킨다() {
    #expect(
      CoupleRemoteAssets.url(for: "https://kongdak-cdn.meonjal.app/items/hat.png")?.absoluteString
        == "https://kongdak-cdn.meonjal.app/items/hat.png"
    )
    #expect(CoupleRemoteAssets.url(for: "http://kongdak-cdn.meonjal.app/items/hat.png") == nil)
    #expect(CoupleRemoteAssets.url(for: "https://evil.example.com/items/hat.png") == nil)
  }
}
