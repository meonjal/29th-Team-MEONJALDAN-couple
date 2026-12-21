# couple

커플을 위한 네이티브 모바일 앱(iOS SwiftUI · Android Jetpack Compose)과 사용자·관리자용 NestJS API를 한 저장소에서 개발한다. 구조와 결정 배경은 [docs/README.md](docs/README.md)의 ADR, 작업 규칙은 [AGENTS.md](AGENTS.md)를 본다.

## 시작하기

```sh
nvm use            # Node 24
corepack enable    # pnpm (package.json의 packageManager 버전)
pnpm install
```

네이티브 앱은 추가로 필요하다.

- iOS: Xcode 26 이상, iOS 플랫폼 컴포넌트(Xcode > Settings > Components), `brew install xcodegen`
- Android: JDK 21, Android SDK (Android Studio로 설치). 부족한 SDK 플랫폼은 첫 빌드 때 자동으로 받는다

## 실행

| 명령                                  | 내용                                                                     |
| ------------------------------------- | ------------------------------------------------------------------------ |
| `pnpm nx run backend:serve-user-api`  | 사용자 API http://localhost:3000/api, Swagger http://localhost:3000/docs |
| `pnpm nx run backend:serve-admin-api` | 관리자 API http://localhost:3001/api, Swagger http://localhost:3001/docs |
| `pnpm nx run ios:generate`            | Couple.xcodeproj 생성 후 Xcode로 열어 실행                               |
| `pnpm nx run android:build`           | 디버그 APK 빌드. 실행은 Android Studio로 `apps/android`를 연다           |

두 API 명령은 별도 터미널에서 동시에 실행할 수 있다. 기존 `pnpm nx serve backend`는 사용자 API를 실행한다. 관리자 API에는 공통 상태 확인 경로만 등록되어 있다. 두 서버의 응답은 `X-Couple-Service` 헤더로 구분한다.

## 검증

| 명령                   | 내용                                                     |
| ---------------------- | -------------------------------------------------------- |
| `pnpm check`           | 바뀐 프로젝트의 lint, typecheck, test (iOS·Android 포함) |
| `pnpm e2e`             | 백엔드 E2E                                               |
| `pnpm format`          | Prettier 적용                                            |
| `pnpm docs:check`      | 문서 링크·구성 표 검사                                   |
| `pnpm api:generate`    | user-api OpenAPI → Swift·Kotlin 클라이언트 재생성        |
| `pnpm api:check`       | 사용자·관리자 API의 요청 및 응답 예시 검사               |
| `pnpm tokens:generate` | 디자인 토큰 → Swift·Kotlin 재생성                        |
| `pnpm native:check`    | iOS·Android 모듈 경계 검사                               |
| `pnpm tokens:check`    | 디자인 토큰 대신 직접 적은 값 검사                       |
| `pnpm graph`           | 프로젝트 의존 관계 보기                                  |

## 개발 문서

[로컬 DB와 sample 실행](apps/backend/docs/setup.md) · [API 규약](docs/api-conventions.md) · [배포](docs/deployment.md) · [전체 문서](docs/README.md)

## 맥 전용 백엔드와 DB

`bash tools/scripts/install-couple-onprem.sh`로 PostgreSQL 17과 배포 파일을 설치한다. 운영 Compose 프로젝트는 `couple`, 루트의 개발용 Compose 프로젝트는 `couple-dev`이다. Docker Desktop의 `couple` 그룹 안에서 `admin-api`, `user-api`, `postgres`를 함께 관리한다. 사용자 API는 http://127.0.0.1:8083/api, 관리자 API는 http://127.0.0.1:8084/api, DB는 127.0.0.1:5433을 사용한다. main 머지 후 CI 검증, 두 API의 GHCR 이미지 게시, 맥 배포가 자동으로 이어진다. main 자동 배포 후 GitHub 호스팅 러너에서 두 외부 API의 배포 커밋과 Swagger 화면을 검증한다. 검증 실패 시 컨테이너를 유지하고 Backend CD를 실패로 표시한다. 이미지 배포와 전용 GitHub Actions runner 설정은 [운영 안내](docs/deployment.md)를 따른다.

외부 사용자 API 기본 주소는 `https://couple-user-api.meonjaldan.workers.dev/api`이다. [사용자 Swagger](https://couple-user-api.meonjaldan.workers.dev/docs) · [배포 상태 확인](https://couple-user-api.meonjaldan.workers.dev/api/test)

관리자 주소는 `https://couple-admin-api.meonjaldan.workers.dev/api`이다. [관리자 Swagger](https://couple-admin-api.meonjaldan.workers.dev/docs)와 상태 조회만 공개한다.
