# backend (NestJS)

루트 [AGENTS.md](../../AGENTS.md)를 먼저 따른다.

## 폴더 구조

업무(도메인)별 모듈로 나누고, 모듈 안은 헥사고날·클린 아키텍처로 구성한다.

```
src/
├── user-api.ts              # 사용자 서버 진입점
├── admin-api.ts             # 관리자 서버 진입점
├── app/                     # 각 루트 모듈과 공통 API 설정
├── <domain>/
│   ├── domain/              # 엔티티, 도메인 규칙. Nest·DB에 의존하지 않는다
│   ├── application/         # Service, Tx, 공개 계약(index.ts)
│   │   ├── inbound/         # UseCase, dto/{행위}.dto.ts의 Command·Result
│   │   └── outbound/        # CommandPort, QueryPort
│   ├── presentation/        # Controller, dto/의 Request·Response, 오류 변환
│   ├── infra-persistence/
│   │   ├── command/         # Drizzle CommandAdapter, Mapper
│   │   └── query/           # Drizzle QueryAdapter
│   ├── infra-external/      # 소셜 인증 등 외부 연동
│   └── <domain>.module.ts
└── health/                  # 헬스 체크 (도메인이 아니라 단순 구조)
```

[sample](src/sample/sample.module.ts)을 기준으로 업무 개념마다 모듈을 만든다. 필요한 행위와 어댑터만 추가한다.

- 의존 방향은 `presentation → application → domain`, `infra-persistence → application, domain`이다. 외부 연동은 `infra-external/`에 둔다.
- UseCase와 Port는 데코레이터 없는 추상 클래스로 정의한다. 모듈에서 `useClass`로 구현체를 연결하고 다른 업무에는 UseCase만 export한다. Controller는 application 공개 진입점에서 계약을 가져온다.
- Request와 Pipe는 전송 형식을, Command 생성자는 정규화·범위·입력 간 조건을 검증한다. HTTP 외 호출도 같은 Command를 만든다. 업무 오류만 HTTP 경계에서 변환한다.
- Service는 흐름과 외부 호출을 조율한다. 외부 API 호출은 Tx 진입 전에 마친다. 인증 정보와 개인정보를 로그에 남기지 않는다.
- Domain은 Nest·ORM에 의존하지 않는다. private 생성자, 업무별 정적 팩토리, readonly 필드를 사용한다. 변경은 업무 메서드에서 불변식을 확인한 뒤 private apply로 반영한다. 복원은 reconstitute로 분리한다. DB 입력값 변환은 Mapper가 담당한다.
- DB 연결과 트랜잭션 문맥은 app에서 조립한다. [Drizzle 테이블](src/app/schema.ts)과 [마이그레이션](db/migrations/)을 함께 관리한다. 변경 시 `pnpm nx run backend:db-generate`로 새 SQL을 생성하고 메타데이터와 함께 커밋한다. 적용된 SQL은 수정하지 않는다. 자동 동기화는 끈다.

## CQRS

- 업무 목적에 따라 포트를 나눈다. 변경에 필요한 조회, 잠금, 중복 확인과 저장은 CommandPort가 담당한다. Tx 쓰기 메서드에만 `@Transactional()`을 붙이고 Drizzle CommandAdapter에서 `TransactionHost.tx`를 사용한다. 외부 네트워크 호출은 Tx 밖에서 수행한다.
- 화면 조회는 QueryPort를 통해 필요한 필드만 읽기 모델로 반환한다. QueryAdapter는 `Database.client`의 Drizzle 쿼리 빌더를 사용한다. PostgreSQL 전용 표현식은 `sql` 템플릿에 값을 바인딩한다.
- 조회와 쓰기는 PostgreSQL 연결 풀을 공유한다. QueryPort는 트랜잭션에 참여하지 않으므로 Tx에서 호출하지 않는다. DB 설정은 `PGHOST`, `PGPORT`, `PGDATABASE`, `PGUSER`, `PGPASSWORD`를 사용한다. 운영은 `PGPASSWORD_FILE`을 우선한다.
- `pnpm nx run backend:lint-sql`은 Squawk로 `db/migrations/*.sql`을 검사한다. Drizzle 쿼리와 실제 스키마의 호환성은 `pnpm nx e2e backend`로 확인한다.

## 실행 모듈

- [UserApiModule](src/app/user-api.module.ts)과 [AdminApiModule](src/app/admin-api.module.ts)에 대상별 모듈과 컨트롤러를 등록한다. 양쪽이 공유하는 업무 모듈은 UseCase를 export하고 대상별 컨트롤러는 각 루트에서 조립한다.
- [ApiCoreModule](src/app/api-core.module.ts)은 트랜잭션과 헬스 체크를 공유한다. 사용자 전용·관리자 전용 라우트는 여기에 등록하지 않는다.
- `pnpm nx run backend:build-user-api`와 `pnpm nx run backend:build-admin-api`는 각각 `dist/user-api/main.js`와 `dist/admin-api/main.js`를 만든다. `backend:build`와 `backend:serve`는 user-api가 기본이다.

## 배포 이미지

- 서버와 마이그레이션 실행기가 쓰는 외부 패키지는 루트와 앱의 dependencies에 같은 버전 범위로 선언한다. [Dockerfile](../../Dockerfile)은 CI에서 검증한 번들과 대상 플랫폼의 운영 의존성만 사용한다.
- sample은 로컬 개발과 테스트용이다. 기본 서버와 모바일 API 계약에 포함하지 않는다. 실행 방법은 [README](../../README.md)를 참고한다.

## API 계약

- 요청·응답 DTO에 `@ApiProperty`, 컨트롤러에 `@ApiOkResponse` 등을 빠짐없이 붙인다. 이것이 프론트 타입의 원본이다.
- operationId는 메서드 이름이 된다 (`getHealth` → `useGetHealth`). 메서드 이름은 레포 전체에서 겹치지 않게 짓는다.
- API를 바꾸면 `pnpm api:generate`를 실행하고 `openapi.json`과 생성물을 같이 커밋한다.
- 각 서버의 Swagger는 [실행 안내](../../README.md)를 따른다. 모바일용 OpenAPI는 user-api에서만 생성한다.

## 테스트

- 단위: 파일 옆 `*.spec.ts`. domain·application은 DB 없이, 포트를 가짜로 바꿔 테스트한다. `pnpm nx test backend`
- E2E: `test/*.e2e-spec.ts`. `createApp()`으로 실제 앱을 띄워 HTTP로 검증한다. PostgreSQL 17은 Testcontainers로 띄운다. `pnpm nx e2e backend` (캐시 안 함)
