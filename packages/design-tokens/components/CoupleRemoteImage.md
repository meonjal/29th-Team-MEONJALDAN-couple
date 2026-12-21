# CoupleRemoteImage

Cloudflare R2 (`kongdak-assets`, 기본 도메인 `https://kongdak-cdn.meonjal.app`)에서 대용량 캐릭터·일러스트 이미지를 메모리·디스크 캐시와 함께 비동기 로드하는 공용 컴포넌트.

## 인터페이스

- **iOS**: `CoupleRemoteImage(assetKey: String, @ViewBuilder content: (Image) -> Content, @ViewBuilder placeholder: () -> Placeholder)`
- **Android**: `CoupleRemoteImage(assetKey: String, placeholder: @Composable () -> Unit, content: @Composable (ImageBitmap) -> Unit)`

## URL 해석 규칙 (`CoupleRemoteAssets`)

- 기본 베이스 URL: `https://kongdak-cdn.meonjal.app` (iOS는 `Info.plist`의 `AssetCDNBaseURL`로 오버라이드 가능)
- 절대 URL 입력: `https://` 스킴 + 허용된 CDN 호스트와 일치할 때만 허용 (`http://` 및 외부 임의 호스트 거부)
- 상대 키 매핑 (이미지 `url` / `resolveUrl`):
  - `character_me` → `characters/bunny/avatar.png`
  - `character_partner` → `characters/cat/avatar.png`
  - 그 외 상대 경로는 앞뒤 `/` 제거 후 베이스 URL과 결합 (빈 경로는 `nil` / `null`)
- 상대 키 매핑 (3D 모델 `modelUrl` / `resolveModelUrl`):
  - `character_me` → `characters/bunny/model-v1.bin`
  - `character_partner` → `characters/cat/model-v1.bin`

## 캐시 & 안전 정책

- **메모리 캐시**: iOS `NSCache`(32MB 픽셀 바이트 한도), Android `LruCache`(24MB KB 단위 `sizeOf` 재정의)
- **디스크 캐시**: iOS `URLCache`(100MB, `returnCacheDataElseLoad`), Android `cacheDir/couple_cdn_cache`(50MB LRU 정리, 고유 임시 파일 원자적 기록, 손상 파일 자동 삭제 후 재요청)
- **응답 크기 상한**: 10MB 초과 응답 거부, iOS는 백그라운드 스레드에서 디코딩(`preparingForDisplay`)
- **상태 초기화**: `assetKey`가 변경되면 이전 이미지를 잔류시키지 않고 즉시 캐시 조회 또는 플레이스홀더로 초기화
