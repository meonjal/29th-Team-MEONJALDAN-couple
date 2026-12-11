# mobile (Expo, React Native)

루트 [AGENTS.md](../../AGENTS.md)를 먼저 따른다.

## 폴더 구조

```
src/
├── app/          # Expo Router 라우트. 라우트 파일만 둔다
├── features/     # 도메인별 {api, components, hooks, types}. index.ts로만 공개
├── components/   # 앱 공용 UI
├── hooks/
├── lib/
├── stores/
├── utils/
└── test/         # 테스트 공통 헬퍼 (render.tsx)
```

- **`app/`에는 라우트 파일만 둔다.** Expo Router는 `app/` 안의 모든 파일을 라우트로 번들하므로 화면 컴포넌트와 테스트를 두면 앱 번들이 깨진다.
  라우트 파일은 화면을 연결만 한다: `export { HomeScreen as default } from '@/features/home';`
- import 방향: `공용 → features → app`. feature끼리는 import하지 않는다. 린트가 막는다.
- 컴포넌트는 폴더로 묶는다: `HomeScreen/{HomeScreen.tsx, HomeScreen.test.tsx, index.ts}`.
- import 별칭은 `@/` (= `src/`).

## 데이터

- 서버 데이터는 `@couple/api-client`가 생성한 React Query 훅을 그대로 쓴다.
- 여러 쿼리를 조합하거나 가공할 때만 `features/*/api/`에 래퍼를 만든다.
- API 주소는 `EXPO_PUBLIC_API_URL`([.env.example](.env.example)).

## 실행·테스트

- 실행: `pnpm nx start mobile`. 번들 검증: `pnpm nx export mobile`. 스토어 빌드는 `pnpm nx eas-build mobile` (EAS 로그인 필요).
- 네이티브 패키지는 Expo SDK 호환 버전으로 루트에 추가하고, 이 앱 package.json에는 `"*"`로 선언한다.
- 테스트: `pnpm nx test mobile` (jest-expo, RN Testing Library). 렌더링은 `src/test/render.tsx`의 `renderWithProviders`를 쓴다.
- 반드시 테스트: 분기가 있는 hooks·utils, 상태·상호작용이 있는 컴포넌트, 버그 재현.
- 하지 않음: 표시만 하는 컴포넌트, 스냅샷.
- 모바일 E2E는 아직 두지 않는다. API 목(MSW) 설정은 처음 필요해질 때 정한다 ([ADR 0001](../../docs/adr/0001-repo-structure.md)).
