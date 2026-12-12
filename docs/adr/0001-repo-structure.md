# 0001. 레포 구조

- 상태: 승인 (앱·프론트 관련 결정은 [0002](0002-native-apps.md)로 대체)
- 날짜: 2026-12-11

## 배경

couple(네이티브 앱) 서비스를 모노레포로 만든다. cosmetic 레포와 같은 결정을 따르되 앱 구성만 다르다.
팀원 대부분이 AI 에이전트로 작업하므로, 구조 규칙을 문서가 아니라 린트·CI에서 실패하는 검사로 강제하는 것을 우선했다.

## 결정

### 도구

- 모노레포: **Nx + pnpm**. 태그 기반 경계 규칙, `nx affected`, 생성기, `nx graph`를 쓰기 위해 선택했다. Turborepo는 경계 강제가 약해 제외했다.
- 린트·포맷: **ESLint + Prettier**. Nx 경계 규칙이 ESLint 플러그인이라 oxlint 단독 구성은 제외했다.
- 공유 코드 폴더 이름: `packages/`.

### 앱

- 백엔드는 `apps/backend` 하나로 둔다.
- 앱은 Expo(React Native) 네이티브 앱 `apps/mobile` 하나다. 웹 앱은 두지 않는다.
- 두 레포(cosmetic, couple)는 같은 루트 설정·규칙 템플릿을 쓴다.

### API 계약

- 원본은 **백엔드 코드**(Nest DTO + `@nestjs/swagger`)다.
- `nx run backend:openapi` → `apps/backend/openapi.json` → `nx run api-client:generate`(orval) → `packages/api-client/src/generated`.
- 생성물은 커밋한다. PR에서 API 변경이 diff로 보이게 하기 위해서다.
- orval은 타입, React Query 훅, MSW 핸들러를 함께 만든다. MSW 핸들러는 `@couple/api-client/mocks`로만 노출한다.

### 태그와 경계

| 태그                       | 의미                       | import 가능 대상            |
| -------------------------- | -------------------------- | --------------------------- |
| `scope:mobile` / `backend` | 앱 소속                    | 자기 scope + `scope:shared` |
| `scope:shared`             | 공용 패키지                | `scope:shared`              |
| `type:app`                 | 실행 앱                    | api-client, util            |
| `type:api-client`          | 생성된 API 클라이언트      | util                        |
| `type:util`                | 범용 유틸 (필요할 때 생성) | util                        |

추가 금지: backend → api-client.
정의 원본은 루트 `eslint.config.mjs`다.

### 백엔드 내부 구조

업무(도메인)별 모듈로 나누고 모듈 안은 헥사고날·클린 아키텍처로 구성한다.

```
src/<domain>/
├── domain/                  # 엔티티, 도메인 규칙 (프레임워크 의존 없음)
├── application/             # 유스케이스, 포트(인터페이스)
├── adapters/
│   ├── in/http/             # 컨트롤러, 요청·응답 DTO
│   └── out/persistence/     # 리포지토리 구현
└── <domain>.module.ts
```

### 프론트 내부 구조 (Next, RN 공통)

FSD 대신 현업에서 흔한 기능별 구조(Bulletproof React 방식)를 쓴다.

```
src/
├── app/          # 라우트 (Next App Router / Expo Router)
├── features/     # 도메인별 {api, components, hooks, types}
├── components/   # 공용 UI
├── hooks/
├── lib/
├── stores/
└── utils/
```

- import 방향은 `공용 → features → app` 한쪽으로만 흐른다. feature끼리는 import하지 않는다.
- Expo Router는 `app/` 안의 모든 파일을 라우트로 번들한다. `app/`에는 라우트 파일만 두고, 화면 컴포넌트와 테스트는 `features/`에 둔다.
- 컴포넌트는 폴더 하나에 묶는다: `Button/{Button.tsx, Button.test.tsx, index.ts}`. hooks·utils는 파일 두 개(`useX.ts`, `useX.test.ts`)로 둔다.
- 강제 수단: `tools/eslint/frontend-boundaries.mjs` (`app-boundaries/no-restricted-paths`).

### 테스트

| 종류                            | 위치                              | 도구                           | Nx 타깃 | 캐시 |
| ------------------------------- | --------------------------------- | ------------------------------ | ------- | ---- |
| mobile 단위                     | 파일 옆 `*.test.ts(x)`            | jest-expo + RN Testing Library | `test`  | O    |
| 백엔드 단위                     | 파일 옆 `*.spec.ts`               | Jest                           | `test`  | O    |
| 백엔드 E2E (HTTP + 실제 의존성) | `apps/backend/test/*.e2e-spec.ts` | Jest + Supertest               | `e2e`   | X    |
| 모바일 E2E                      | 보류                              | —                              | —       | —    |

클라이언트 최소 기준:

- 반드시 테스트한다: 분기가 있는 로직·훅, 상태가 있는 컴포넌트, 앱별 핵심 흐름 E2E 3~5개, 버그 재현.
- 하지 않는다: 표시만 하는 컴포넌트, 스냅샷, 생성된 api-client 코드.
- 커버리지 목표는 두지 않는다.
- API 목: MSW 3이 ESM 전용이라 jest-expo에서 바로 로드되지 않는다. API를 호출하는 화면 테스트가 처음 필요해질 때 설정 방법을 정한다.

### 문서와 AI 지침

- 루트 `AGENTS.md`에 공통 규칙, 각 앱 폴더 `AGENTS.md`에 앱 규칙을 둔다.
- `CLAUDE.md`는 같은 폴더 `AGENTS.md`의 심볼릭 링크다. Gemini CLI는 `contextFileName`으로 `AGENTS.md`를 읽는다.
- 레포 전체에 걸친 결정은 `docs/adr/`, 앱 내부 설계는 앱 폴더에 둔다.

### 강제 수단

- 커밋 시 git hook(lefthook): 바뀐 파일만 ESLint 자동 수정 → Prettier → 문서 검사. 푸시 시 `nx affected -t lint typecheck test`.
  AI 도구마다 hook 방식이 달라 모든 도구에 공통으로 걸리는 git hook을 쓴다.
- 문서 최신화: `pnpm docs:check`(링크, 레포 구성 표, CLAUDE.md 링크, ADR 목록)를 hook·CI에서 실행하고, 주 1회 doc-gardening 에이전트가 코드와 어긋난 문서를 고치는 PR을 연다.
- 생성물 보호: Claude Code는 `.claude/settings.json`의 `permissions.deny`로 편집을 막는다. 다른 도구는 CI의 생성물 일치 검사로 잡는다.

## 결과

- 구조 위반은 `pnpm lint`에서 실패한다. AI가 규칙을 어겨도 CI에서 걸린다.
- Nx 설정과 플러그인 버전 업그레이드(`nx migrate`)를 관리해야 한다.
- 백엔드 API를 바꾸면 생성 명령을 실행해야 프론트 타입이 갱신된다.
