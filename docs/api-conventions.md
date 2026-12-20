# API 규약

사용자와 관리자 API는 각각 `/api`를 기본 경로로 사용한다. 실행 중인 서버의 `/docs`에서 호출 조건과 예시를 확인한다. 모바일은 생성된 [iOS APIClient](../apps/ios/APIClient/Package.swift)와 [Android network](../apps/android/core/network/build.gradle.kts)를 사용한다.

- `@ApiOperation`에 동작과 호출 조건을, `@ApiSchema`와 `@ApiProperty`에 모델과 필드 설명을 작성한다. 메서드 이름이 operationId가 되므로 한 명세 안에서 중복을 피한다.
- JSON 요청과 각 응답 상태에 스키마와 이름 있는 예시를 제공한다. 204에는 본문을 선언하지 않는다.
- 업무 성공 응답의 값은 `data`에 담는다. 실패 응답은 `error.code`로 구분하며 `error.message`와 선택적인 필드별 메시지 `error.fields`를 제공한다.
- 상태 확인은 기존 최상위 `status` 형식을 유지한다. `/api/health`는 프로세스, `/api/ready`는 DB 연결, `/api/test`는 DB 연결과 빌드 커밋을 확인한다. DB를 사용할 수 없으면 ready와 test는 503을 반환한다.

`pnpm api:generate`로 모바일 계약을 갱신한다. `pnpm api:check`는 두 서버의 OpenAPI 예시를 스키마와 대조한다. 관리자 명세는 `apps/backend/dist/admin-openapi.json`에 임시로 생성한다. 개발용 sample은 Swagger E2E에서 검사한다.
