# couple

Nx + pnpm 모노레포. 구조와 결정 배경은 [docs/adr/0001-repo-structure.md](docs/adr/0001-repo-structure.md), 작업 규칙은 [AGENTS.md](AGENTS.md)를 본다.

## 시작하기

```sh
nvm use            # Node 24
corepack enable    # pnpm (package.json의 packageManager 버전)
pnpm install
```

## 실행

| 명령                                  | 내용                                                                     |
| ------------------------------------- | ------------------------------------------------------------------------ |
| `pnpm nx run backend:serve-user-api`  | 사용자 API http://localhost:3000/api, Swagger http://localhost:3000/docs |
| `pnpm nx run backend:serve-admin-api` | 관리자 API http://localhost:3001/api, Swagger http://localhost:3001/docs |
| `pnpm nx start mobile`                | Expo 개발 서버                                                           |

두 명령은 별도 터미널에서 동시에 실행할 수 있다. 기존 `pnpm nx serve backend`는 사용자 API를 실행한다. 관리자 API에는 공통 상태 확인 경로만 등록되어 있다. 두 서버의 응답은 `X-Couple-Service` 헤더로 구분한다.

## 검증

| 명령                | 내용                                  |
| ------------------- | ------------------------------------- |
| `pnpm check`        | 바뀐 프로젝트의 lint, typecheck, test |
| `pnpm e2e`          | 백엔드 E2E                            |
| `pnpm format`       | Prettier 적용                         |
| `pnpm docs:check`   | 문서 링크·구성 표 검사                |
| `pnpm api:generate` | user-api OpenAPI → api-client 재생성  |
| `pnpm graph`        | 프로젝트 의존 관계 보기               |

## sample API 실행

Docker와 PostgreSQL 17을 사용한다. 아래 명령은 로컬 개발용이다. 볼륨을 다시 쓸 때는 최초에 설정한 같은 비밀번호를 사용한다.

```sh
export POSTGRES_PASSWORD="$(openssl rand -hex 16)"
docker compose up -d --wait postgres
export PGHOST=127.0.0.1 PGPORT=5433 PGDATABASE=couple PGUSER=postgres PGPASSWORD="$POSTGRES_PASSWORD"
MIGRATION_DATABASE_URL="postgresql://postgres:${PGPASSWORD}@127.0.0.1:5433/couple" pnpm nx run backend:db-migrate
ENABLE_SAMPLE_API=true pnpm nx run backend:serve-user-api
```

다른 터미널에서 등록 후 응답의 `data.id`로 조회한다.

```sh
curl --json '{"name":"첫 데이트"}' http://localhost:3000/api/samples
curl "http://localhost:3000/api/samples/<id>"
```

sample은 user-api 개발 모드에서 명시적으로 켰을 때만 사용한다. 기본 서버와 운영 이미지의 API, 모바일용 OpenAPI에는 포함하지 않는다. `/api/health`는 DB 없이 응답하고 `/api/ready`는 PostgreSQL 연결을 확인한다. `/api/test`는 연결 상태와 배포 커밋을 반환한다. DB 설정이 없거나 연결할 수 없으면 후자 두 경로는 503을 반환한다.

스키마 변경 후 `pnpm nx run backend:db-generate`로 SQL을 생성하고 `pnpm nx run backend:db-check`, `pnpm nx run backend:lint-sql`로 검사한다. `pnpm nx e2e backend`는 Docker에서 독립된 테스트 DB를 띄운다.

[설계 결정](docs/adr/0002-backend-persistence.md)과 [Actions 및 배포 설정](docs/deployment.md)을 참고한다.
