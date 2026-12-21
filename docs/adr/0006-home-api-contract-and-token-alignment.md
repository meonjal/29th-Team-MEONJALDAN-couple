# 0006. 홈 API 계약 선고정 및 Figma 디자인 토큰 정렬

- 상태: 승인
- 날짜: 2026-12-19
- 관련 이슈: #11

## 배경

콩닥 P0 핵심 화면인 홈(`6.2 홈`, Figma `98:1126`)을 iOS·Android·Backend에서 동시에 착수해야 하지만, 두 가지 선행 제약이 있다.

1. 현재 `apps/backend`의 `user-api`는 상태 확인(`health`) 외에 실제 도메인 테이블과 소셜 인증(`6.1 가입·커플 연결`)이 아직 구축되지 않았다.
2. 현재 `packages/design-tokens/tokens/`에는 자리표시자 토큰(핑크 브랜드 등)만 들어 있고, Figma `home` 시안에서 사용하는 실제 시맨틱 토큰(`bg/page`, `bg/surface`, `bg/muted`, `bg/inverse`, `text/title`, `text/bubble`, `icon/*`) 및 커스텀 폰트 3종(`MemomentKkukkukk`, `Gaegu Bold`, `Pretendard Medium`)이 아직 반영되지 않았다.

## 결정

### 1. 홈 API 계약 선고정 (`InMemoryHomeQueryAdapter` 우선 도입)

- `apps/backend/src/home`을 `sample` 모듈의 최신 계층 구조(`domain` / `application` / `presentation` / `infra-persistence`)에 맞춰 `user-api` 전용 업무 모듈로 생성한다.
- 조회 포트는 `HomeQueryPort` 추상 클래스로 정의하고, DB·인증(`6.1`)이 도입되기 전까지 `InMemoryHomeQueryAdapter`를 연결해 `GET /api/home` (`operationId: getHome`, `data` 성공 응답 래핑) OpenAPI 계약을 먼저 확정한다.
- `pnpm api:generate`로 `apps/backend/openapi.json`, `apps/ios/APIClient`, `apps/android/core/network/.../generated`를 즉시 생성해 iOS·Android가 백엔드 DB 구축을 기다리지 않고 병렬 개발할 수 있게 한다.

### 2. Figma Variables 기반 시맨틱 토큰 전환 및 공용 컴포넌트 명세 선행

- `packages/design-tokens/tokens/`에 Figma `콩닥` 파일의 실제 Variables를 반영하고 기존 `CoupleButton` 호환 토큰을 유지한 채 `pnpm tokens:generate`로 `Tokens.swift`와 `Tokens.kt`를 재생성한다.
- `TopNavBar`, `BottomNavBar`, `SpeechBubble` 공용 컴포넌트는 구현 전에 `packages/design-tokens/components/*.md` 명세를 먼저 작성해 iOS·Android의 속성·상태·토큰 사용을 맞춘다.
- 시안의 커스텀 폰트 3종(`MemomentKkukkukk`, `Gaegu Bold`, `Pretendard`)과 소형 UI 아이콘은 `packages/design-tokens/assets/`(SSOT)에서 `pnpm assets:generate`로 iOS/Android 번들에 동기화하고, 대용량 캐릭터 이미지(`character_me`, `character_partner`)와 3D 모델(GLB)은 Cloudflare R2(`kongdak-assets`, `https://kongdak-cdn.meonjal.app`)에서 디스크·메모리 캐시와 함께 원격 로드하며, 테스트·오프라인 환경에 대비한 안전한 시스템 폰트/벡터 플레이스홀더 Fallback도 함께 유지한다.

## 고려한 대안

| 대안                                                                                     | 장점                                                                                                    | 단점 / 기각 이유                                                |
| :--------------------------------------------------------------------------------------- | :------------------------------------------------------------------------------------------------------ | :-------------------------------------------------------------- |
| **채택안: `InMemoryHomeQueryAdapter`로 `GET /api/home` OpenAPI 선고정 + 토큰 즉시 전환** | iOS·Android·Backend 병렬 개발 가능, QueryPort 분리 덕분에 추후 DB 교체 시 도메인·클라이언트 영향 최소화 | 임시 어댑터 유지 기간 동안 실제 사용자별 데이터는 반환되지 않음 |
| **기각안 A: `6.1 가입·커플 연결` + DB 구축 후 홈 착수**                                  | 실제 DB와 인증을 한 번에 연동 가능                                                                      | P0 핵심 화면 및 디자인 시스템 검증이 크게 지연됨                |
| **기각안 B: 클라이언트 로컬 Mock으로 UI만 먼저 구현**                                    | 백엔드 작업 없이 UI 착수 가능                                                                           | OpenAPI 스키마 불일치로 추후 iOS·Android 양쪽에서 재작업 발생   |

## 제약 및 Non-Goals

- **제약 조건**: `apps/backend`의 의존 방향(`presentation → application → domain`, `infra-persistence → application, domain`)과 네이티브 모듈 경계(`pnpm native:check`), 생성물 직접 수정 금지 규칙을 준수한다.
- **Non-Goals**: 이 결정에서는 DB 스키마 설계, 인증 토큰 방식(`6.1`), 다크 모드 토큰 지원은 다루지 않는다. (별도 ADR로 분리한다.)

## 결과

- **영향 범위**: `packages/design-tokens/tokens/*`, `packages/design-tokens/components/*`, `apps/backend/src/home/*`, `apps/ios/CoupleKit/Sources/HomeFeature/*`, `apps/android/feature/home/*`
- **후속 작업**: DB 및 인증(`6.1`)이 확정되면 `InMemoryHomeQueryAdapter`만 Drizzle 기반 QueryAdapter로 교체한다. (커스텀 폰트·아이콘은 `assets:generate` 번들 동기화, 대용량 캐릭터는 R2 CDN 연동 완료.)
- **검증 방법**: `pnpm check`, `pnpm native:check`, `pnpm docs:check`, `pnpm api:check` 통과 및 `GET /api/home` 단위·E2E 테스트 통과.
