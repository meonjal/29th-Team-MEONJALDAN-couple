# 백엔드 코드 작성 기준

1. [sample](../src/sample/sample.module.ts)처럼 업무가 외부로 공개할 계약을 `application/index.ts`에 모은다. 다른 업무는 공개 UseCase를 호출한다. UseCase와 Port는 데코레이터 없는 추상 클래스로 선언하고 모듈에서 구현체를 주입한다.
2. HTTP 형식은 Request DTO와 Pipe가 검사한다. Command 생성자에서 공백 제거, 길이와 값 사이의 조건을 검사하고, 도메인 팩토리에서 객체의 불변식을 보장한다.
3. Service에서 외부 호출을 마치고 변경을 Tx에 위임한다. `@Transactional()`은 `application/*.tx.ts`에 있는 Tx 클래스 메서드에만 사용한다. 트랜잭션 안에서 필요한 조회는 CommandPort에 둔다.
4. HTTP 경계에서 업무 오류를 [공통 오류 응답](../src/app/http/error-response.ts)으로 변환한다. 로그와 예시에 실제 인증 정보나 개인정보를 쓰지 않는다.
5. 도메인과 유스케이스는 DB 없는 단위 테스트로 검증한다. HTTP 응답, SQL, 롤백과 동시 요청은 Testcontainers E2E에서 확인한다. [아키텍처 검사](architecture.md#경계-검사)도 함께 실행한다.
