# 0006. 홈 화면 도메인 API 분리 및 Figma 디자인 토큰·에셋 정렬

- **상태**: 채택됨
- **날짜**: 2026-12-21
- **관련 문서**: [API 규약](../api-conventions.md), [디자인 토큰](../../packages/design-tokens/AGENTS.md), [ADR 0002. 네이티브 앱 전환](0002-native-apps.md), [ADR 0003. API 실행 분리](0003-api-entrypoints.md)

## 배경

홈 화면(`Issue #11`) 구현 시 두 가지 구조 결정이 필요했다.

1. **백엔드 도메인 경계**: 홈 화면은 내 정보(`User`), 커플·D+N(`Couple`), 미읽음 알림(`Notification`), 최신 미확인 소식(`Activity`)을 함께 보여준다. 화면 단위 모듈(`src/home`)을 업무 도메인으로 두면 비즈니스 규칙이 중복되고 화면 변경이 도메인 계층으로 전파된다.
2. **디자인 토큰 & 에셋 정렬**: Figma 시안의 색상·간격·폰트·아이콘·대용량 캐릭터 에셋을 iOS와 Android가 드리프트 없이 일관되게 사용해야 한다.

## 결정

### 1. 백엔드는 업무 도메인 API로 분리하고, 클라이언트는 `HomeFetcher` 포트 뒤에서 조합한다

- 백엔드에는 화면 종속적인 `home` 업무 모듈을 두지 않는다. 각 업무 도메인이 자신의 책임에 맞는 API를 제공한다.
  - `User` (`GET /api/users/me`): 내 이름, 캐릭터 정보
  - `Couple` (`GET /api/couples/me`): 상대방 정보, 상대방 캐릭터, 함께한 일수(D+N)
  - `Notification` (`GET /api/notifications/unread-count`): 미읽음 알림 개수
  - `Activity` (`GET /api/activities/latest`): 상대방의 최신 미확인 소식
- 초기 단계에서는 iOS(`HomeFetching`)·Android(`HomeFetcher`)가 `PreviewHomeFetcher` 어댑터로 홈 UI를 먼저 완성하고, 각 업무 도메인 API가 추가되면 `HomeFetcher` 구현체만 도메인 API 병렬 조합 어댑터로 교체한다.
- 추후 네트워크 비용이나 조합 복잡도가 실제로 커지는 시점에 조회 전용 Read Model 또는 BFF 패턴 도입을 검토한다.

### 2. Figma Variables 기반 시맨틱 토큰 전환 및 2-Tier 에셋 관리

- `packages/design-tokens/tokens/`에 Figma `콩닥` Variables를 반영해 `pnpm tokens:generate`로 `Tokens.swift`/`Tokens.kt`를 자동 생성하고, 공용 컴포넌트는 `packages/design-tokens/components/*.md` 명세를 선행한다.
- **소형 고정 UI 에셋(폰트·아이콘 SVG)** 은 `packages/design-tokens/assets/`(SSOT)에서 `pnpm assets:generate`로 iOS·Android 번들에 자동 동기화한다.
- **대용량·동적 에셋(캐릭터 PNG·3D GLB)** 은 Cloudflare R2(`kongdak-assets`, `https://kongdak-cdn.meonjal.app`)에서 `CoupleRemoteImage`로 디스크·메모리 캐시와 함께 원격 로드한다.

## 결과

- 백엔드 업무 모듈은 화면 구조에 오염되지 않고 도메인 책임을 유지한다.
- iOS·Android 홈 화면은 `HomeFetcher` 포트 경계 덕분에 UI 변경 없이 도메인 API 연동으로 자연스럽게 전환할 수 있다.
