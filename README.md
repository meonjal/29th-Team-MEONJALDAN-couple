# couple

Nx + pnpm 모노레포. 구조와 결정 배경은 [docs/adr/0001-repo-structure.md](docs/adr/0001-repo-structure.md), 작업 규칙은 [AGENTS.md](AGENTS.md)를 본다.

## 시작하기

```sh
nvm use            # Node 24
corepack enable    # pnpm (package.json의 packageManager 버전)
pnpm install
```

## 실행

| 명령                    | 내용                                                                   |
| ----------------------- | ---------------------------------------------------------------------- |
| `pnpm nx serve backend` | API 서버 http://localhost:3000/api, Swagger http://localhost:3000/docs |
| `pnpm nx start mobile`  | Expo 개발 서버                                                         |

## 검증

| 명령                | 내용                                  |
| ------------------- | ------------------------------------- |
| `pnpm check`        | 바뀐 프로젝트의 lint, typecheck, test |
| `pnpm e2e`          | 백엔드 E2E                            |
| `pnpm format`       | Prettier 적용                         |
| `pnpm docs:check`   | 문서 링크·구성 표 검사                |
| `pnpm api:generate` | 백엔드 OpenAPI → api-client 재생성    |
| `pnpm graph`        | 프로젝트 의존 관계 보기               |

## sample API 실행

Docker와 PostgreSQL 17을 사용한다. 아래 명령은 로컬 개발용이다. 볼륨을 다시 쓸 때는 최초에 설정한 같은 비밀번호를 사용한다.

```sh
export POSTGRES_PASSWORD="$(openssl rand -hex 16)"
docker compose up -d --wait postgres
export DATABASE_URL="postgresql://postgres:${POSTGRES_PASSWORD}@127.0.0.1:5433/couple"
MIGRATION_DATABASE_URL="$DATABASE_URL" pnpm nx run backend:db-migrate
pnpm nx serve backend
```

다른 터미널에서 등록 후 응답의 `data.id`로 조회한다.

```sh
curl --json '{"name":"첫 데이트"}' http://localhost:3000/api/samples
curl "http://localhost:3000/api/samples/<id>"
```

`DATABASE_URL`이 없으면 sample API는 503을 반환한다. 헬스 체크와 OpenAPI 생성에는 DB가 필요 없다. 조회 전용 연결은 `READ_DATABASE_URL`로 지정한다. 운영에서는 DDL 권한을 가진 `MIGRATION_DATABASE_URL`을 마이그레이션 작업에만 제공한다.

스키마 변경 후 `pnpm nx run backend:db-generate`로 SQL을 생성하고 `pnpm nx run backend:db-check`, `pnpm nx run backend:lint-sql`로 검사한다. `pnpm nx e2e backend`는 Docker에서 독립된 테스트 DB를 띄운다.

[설계 결정](docs/adr/0002-backend-persistence.md)과 [Actions 및 배포 설정](docs/deployment.md)을 참고한다.
