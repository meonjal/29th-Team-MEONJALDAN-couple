# backend (NestJS)

루트 [AGENTS.md](../../AGENTS.md)를 먼저 따른다.

## 작업 순서

1. [요구사항과 용어](../../docs/README.md)에서 구현할 동작과 예외를 확인한다.
2. [아키텍처](docs/architecture.md)와 [코드 작성 기준](docs/coding-conventions.md)을 따른다. 업무 모듈은 [sample](src/sample/sample.module.ts)을 참고한다.
3. 실행 대상에 따라 [user-api](src/app/user-api.module.ts) 또는 [admin-api](src/app/admin-api.module.ts)에 등록한다. 각 서버는 `/api` 접두사를 쓴다. 관리자 업무는 관리자 서버에만 등록하고 인증·권한 검증을 적용한다.
4. `pnpm nx test backend`로 단위 테스트와 계층·계약 검사를 실행한다. 새 규칙은 정상·실패 사례를 함께 검증한다.

## DB

[로컬 설정과 마이그레이션](docs/setup.md)을 따른다. [스키마](src/app/schema.ts)를 수정하면 `pnpm nx run backend:db-generate`로 SQL과 메타데이터를 생성한다. 새 테이블과 컬럼에 설명을 추가하고 E2E로 검증한다. 이미 적용된 SQL은 수정하지 않는다.

## 배포 이미지

- 서버와 마이그레이션 실행기가 쓰는 외부 패키지는 루트와 앱의 dependencies에 같은 버전 범위로 선언한다. [Dockerfile](../../Dockerfile)은 CI에서 검증한 번들과 대상 플랫폼의 운영 의존성만 사용한다.
- sample은 로컬 개발과 테스트용이다. 기본 서버와 모바일 API 계약에 포함하지 않는다. 실행 방법은 [로컬 실행 문서](docs/setup.md)를 참고한다.

## API 계약

- [공통 API 규약](../../docs/api-conventions.md)에 따라 호출 조건, 모델 설명과 예시를 작성하고 `pnpm api:check`로 검증한다.

- 요청·응답 DTO에 `@ApiProperty`, 컨트롤러에 `@ApiOkResponse` 등을 빠짐없이 붙인다. 이것이 프론트 타입의 원본이다.
- operationId는 메서드 이름이 된다 (`getHealth` → `useGetHealth`). 메서드 이름은 레포 전체에서 겹치지 않게 짓는다.
- API를 바꾸면 `pnpm api:generate`를 실행하고 `openapi.json`과 생성물을 같이 커밋한다.
- 각 서버의 Swagger는 [실행 안내](../../README.md)를 따른다. 모바일용 OpenAPI는 user-api에서만 생성한다.

## 테스트

- 단위: 파일 옆 `*.spec.ts`. domain·application은 DB 없이, 포트를 가짜로 바꿔 테스트한다. `pnpm nx test backend`
- E2E: `test/*.e2e-spec.ts`. `createApp()`으로 실제 앱을 띄워 HTTP로 검증한다. PostgreSQL 17은 Testcontainers로 띄운다. `pnpm nx e2e backend` (캐시 안 함)
