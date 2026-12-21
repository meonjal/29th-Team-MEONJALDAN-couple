# AGENTS.md

이 레포에서 작업하는 모든 AI 에이전트와 사람이 따르는 공통 규칙이다.
CLAUDE.md는 이 파일의 심볼릭 링크이고, Gemini CLI는 `.gemini/settings.json`에서 이 파일을 읽는다.
앱별 규칙은 각 앱 폴더의 AGENTS.md에 있다. 해당 폴더에서 작업할 때 함께 읽는다.

## 레포 구성

| 경로                     | 역할                                             | 태그                        |
| ------------------------ | ------------------------------------------------ | --------------------------- |
| `apps/ios`               | 커플 iOS 앱 (SwiftUI)                            | `scope:ios`, `type:app`     |
| `apps/android`           | 커플 Android 앱 (Jetpack Compose)                | `scope:android`, `type:app` |
| `apps/backend`           | user-api·admin-api (NestJS)                      | `scope:backend`, `type:app` |
| `packages/design-tokens` | Figma에서 내보낸 디자인 토큰 → Swift·Kotlin 생성 | `type:tokens`               |

인스타그램 피드 설정·문구·이미지는 `.feed-maker`에 둔다. [feed-maker 플러그인](https://github.com/meonjal/meonjaldan-plugins)이 읽으며 앱 빌드와는 무관하다.

결정 배경은 [ADR 0001](docs/adr/0001-repo-structure.md)(레포 구조), [ADR 0002](docs/adr/0002-native-apps.md)(네이티브 앱 전환)에 있다.

## 반드시 지킬 것

- 명령은 `pnpm nx ...`로 실행한다. 의존성은 루트에서 `pnpm add -w`로 추가하고, 앱이 쓰는 워크스페이스 패키지는 앱 package.json에 `workspace:*`로 선언한다.
- 새 UI 컴포넌트·유틸을 만들기 전에 `packages/design-tokens/components` 명세와 각 앱의 `DesignSystem/Components`·공통 유틸을 먼저 검색해 기존 코드를 재사용한다.
- 작업을 마치면 `pnpm check`(`nx affected -t lint typecheck test`)를 통과시킨다. 실패를 남긴 채 끝내지 않는다.
- 경계 규칙(백엔드 `@nx/enforce-module-boundaries`, `app-boundaries/no-restricted-paths`, 네이티브 `pnpm native:check`)을 끄거나 우회하지 않는다. 걸리면 코드 위치를 옮긴다.
- 생성물은 직접 고치지 않는다. 원본을 바꾸고 다시 생성해 결과를 함께 커밋한다. Claude Code는 `.claude/settings.json`에서 편집이 막혀 있다.
  - API: 백엔드 코드 → `pnpm api:generate` → `apps/backend/openapi.json`, `apps/ios/APIClient`, `apps/android/core/network/.../generated` (`pnpm api:check`로 [API 규약](docs/api-conventions.md) 검증)
  - 디자인 토큰: `packages/design-tokens/tokens` → `pnpm tokens:generate` → iOS·Android의 `Generated`/`generated` 폴더
  - 공용 에셋: `packages/design-tokens/assets` → `pnpm assets:generate` → iOS `Assets.xcassets`/`Fonts`, Android `res/drawable`/`res/font`
- 백엔드는 하나의 Nx 프로젝트 안에서 [사용자·관리자 API를 분리](docs/adr/0003-api-entrypoints.md)한다. 모바일 계약은 user-api에서만 생성한다.
- 백엔드 업무 모듈은 [sample 구조](apps/backend/AGENTS.md)를 따른다. Drizzle 스키마를 바꾸면 `pnpm nx run backend:db-generate`로 SQL과 메타데이터를 생성하고 함께 커밋한다. [설계 결정](docs/adr/0002-backend-persistence.md)과 [배포 절차](docs/deployment.md)를 참고한다.
- 새 TS 앱·패키지는 Nx 생성기(`pnpm nx g ...`)로 만들고 `scope:*`, `type:*` 태그를 붙인다. 네이티브 모듈 추가는 각 앱 AGENTS.md를 따른다. 실제로 필요해지기 전에는 만들지 않는다.
- 커밋·푸시할 때 git hook(lefthook)이 린트 자동 수정, 포맷, 문서 검사(커밋)와 affected 검사(푸시)를 실행한다. `--no-verify`로 건너뛰지 않는다.
- GitHub Actions의 `uses:`는 40자리 커밋 SHA로 고정하고 버전을 주석으로 단다(`@<sha> # v1.2.3`). 새 워크플로·job에는 최소 `permissions:`와 `timeout-minutes`를 둔다. CI의 zizmor가 검사하고, Dependabot이 액션 갱신 PR을 연다.
- 비밀 값은 커밋하지 않는다. 앱별 `.env.example`에 키 이름만 둔다.
- main 머지 후 전체 CI → 두 API 이미지 게시 → 맥 배포를 자동 실행한다. 실패한 CI와 PR 실행은 배포하지 않는다. main 자동 배포 후 GitHub 호스팅 러너에서 두 외부 API의 배포 커밋과 Swagger 화면을 검증한다. 검증 실패 시 컨테이너를 유지하고 Backend CD를 실패로 표시한다. 수동 배포는 성공한 main 실행 ID로 유지한다.
- 맥 배포는 [설치기](tools/scripts/install-couple-onprem.sh)로 운영 파일을 갱신한다. Compose 프로젝트 `couple` 안에 `admin-api`, `user-api`, `postgres`를 함께 둔다. DB 볼륨은 외부 리소스 `couple-onprem_couple-data`를 보존한다. couple 전용 포트는 user-api 8083, admin-api 8084, PostgreSQL 5433이다. cosmetic 인프라와 비밀번호·볼륨·네트워크를 공유하지 않는다.
- Cloudflare 관리형 Tunnel 하나와 API별 Worker·VPC 서비스를 사용한다. 두 도메인에서 Swagger를 제공한다. 관리자 Worker는 상태 확인과 Swagger 조회만 허용한다. DB는 맥 내부에서만 접근한다. 터널 토큰은 저장소 밖에 둔다.

## 문서

- 구조·명령·규칙을 바꾸면 관련 AGENTS.md·README·ADR을 **같은 PR에서** 고친다.
- `pnpm docs:check`가 깨진 링크, 레포 구성 표 누락, CLAUDE.md 링크, ADR 목록을 검사한다. 커밋 hook과 CI에서도 돈다.
- 매주 doc-gardening 워크플로가 코드와 어긋난 문서를 찾아 PR을 연다(API 키가 설정된 경우).

## 테스트

- 백엔드 단위 테스트는 대상 파일 옆 `*.spec.ts`. iOS·Android는 각 모듈의 테스트 폴더(`Tests/`, `src/test/`)에 둔다.
- 로직을 바꾸면 같은 폴더의 테스트를 추가·수정한다. 버그 수정은 재현 테스트부터 작성한다.
- 커버리지 수치를 목표로 테스트를 늘리지 않는다. 기준은 각 앱 AGENTS.md를 따른다.

## 협업

- 브랜치는 `main`에서 짧게 따고(trunk-based) PR로 합친다.
- 커밋은 Conventional Commits를 쓰고 scope는 프로젝트 이름으로 한다. 예: `feat(ios): 기념일 등록 추가`, `fix(backend): ...`
- PR은 [템플릿](.github/pull_request_template.md)을 채운다.
- 레포 전체에 영향을 주는 결정은 `docs/adr/`에 ADR로 남긴다.

<!-- nx configuration start-->
<!-- Leave the start & end comments to automatically receive updates. -->

# General Guidelines for working with Nx

- For navigating/exploring the workspace, invoke the `nx-workspace` skill first - it has patterns for querying projects, targets, and dependencies
- When running tasks (for example build, lint, test, e2e, etc.), always prefer running the task through `nx` (i.e. `nx run`, `nx run-many`, `nx affected`) instead of using the underlying tooling directly
- Prefix nx commands with the workspace's package manager (e.g., `pnpm nx build`, `npm exec nx test`) - avoids using globally installed CLI
- You have access to the Nx MCP server and its tools, use them to help the user
- For Nx plugin best practices, check `node_modules/@nx/<plugin>/PLUGIN.md`. Not all plugins have this file - proceed without it if unavailable.
- NEVER guess CLI flags - always check nx_docs or `--help` first when unsure

## Scaffolding & Generators

- For scaffolding tasks (creating apps, libs, project structure, setup), ALWAYS invoke the `nx-generate` skill FIRST before exploring or calling MCP tools

## When to use nx_docs

- USE for: advanced config options, unfamiliar flags, migration guides, plugin configuration, edge cases
- DON'T USE for: basic generator syntax (`nx g @nx/react:app`), standard commands, things you already know
- The `nx-generate` skill handles generator discovery internally - don't call nx_docs just to look up generator syntax

<!-- nx configuration end-->
