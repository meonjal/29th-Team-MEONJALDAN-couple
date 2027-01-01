# 백엔드 로컬 실행과 DB 설정

저장소 루트에서 [의존성 설치](../../../README.md)를 마친 뒤 아래 명령을 실행한다. DB 없이 서버만 실행하려면 `pnpm nx run backend:serve-user-api` 또는 `pnpm nx run backend:serve-admin-api`를 사용한다.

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

## 오늘의 질문 API와 개발 시드

`GET /api/questions/today`는 로그인 전까지 `X-User-Id` 헤더로 사용자를 구분한다([ADR 0008](../../../docs/adr/0008-temporary-user-header.md)). 마이그레이션 뒤 개발 DB에 커플 1쌍과 질문 5개를 넣는다. 운영 DB에는 넣지 않는다.

```sh
pnpm nx run backend:db-seed-dev
pnpm nx run backend:serve-user-api
curl -H 'X-User-Id: 6f1c2a4e-3b5d-4c7e-9f10-2a3b4c5d6e7f' http://localhost:3000/api/questions/today
```

시드의 사용자는 `6f1c2a4e-3b5d-4c7e-9f10-2a3b4c5d6e7f`(민수)와 `7a2d3b5f-4c6e-4d8f-8a21-3b4c5d6e7f80`(수지)다. iOS·Android 개발 빌드는 민수로 호출한다. 카드 상태를 바꿔 보려면 `question_answers`에 오늘 배정된 `couple_questions.id`와 사용자 ID를 넣거나 지운다. 시드 SQL은 [scripts/seed-dev.sql](../scripts/seed-dev.sql)에 있다.

## DB 설명 추가

새 테이블과 컬럼에는 PostgreSQL 설명을 함께 남긴다. 설명만 추가할 때는 다음 명령으로 빈 마이그레이션을 만들고 [기존 예시](../db/migrations/0001_schema_comments.sql)처럼 제한 시간과 COMMENT 문을 작성한다.

```sh
pnpm nx run backend:db-generate --args="--custom --name=describe_tables"
pnpm nx run backend:db-check
pnpm nx run backend:lint-sql
pnpm nx e2e backend
```

적용한 파일을 수정하면 배포 시 해시 검증이 실패한다. 변경은 항상 새 파일로 추가한다.
