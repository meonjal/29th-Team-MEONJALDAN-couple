# 개발 문서

## 업무와 용어

- [sample 등록·조회](requirements/sample.md)에서 개발용 예제의 호출 조건과 오류를 확인한다.
- [API 규약](api-conventions.md)은 클라이언트와 서버가 공유하는 규칙을 다룬다. [OpenAPI](../apps/backend/openapi.json)는 모바일에서 사용하는 사용자 API 계약이다.
- **업무 모듈**은 하나의 업무 규칙을 구현한다. **실행 모듈**은 사용자와 관리자에게 노출할 업무를 선택한다.
- **CommandPort**는 변경에 필요한 읽기와 쓰기를 담당한다. **QueryPort**는 화면용 데이터를 읽는다.

## 개발과 운영

- [백엔드 아키텍처](../apps/backend/docs/architecture.md) · [코드 작성 기준](../apps/backend/docs/coding-conventions.md) · [DB 설정](../apps/backend/docs/setup.md)
- [iOS 개발](../apps/ios/AGENTS.md) · [Android 개발](../apps/android/AGENTS.md) · [디자인 토큰](../packages/design-tokens/AGENTS.md)
- [협업 규칙](../AGENTS.md#협업) · [GitHub Actions와 배포](deployment.md)

## ADR 목록

- [0001. 레포 구조](adr/0001-repo-structure.md)
- [0002. 커플 앱을 Swift·Kotlin 네이티브로 전환](adr/0002-native-apps.md)
- [0002. 업무 모듈과 PostgreSQL 영속성](adr/0002-backend-persistence.md)
- [0003. 사용자·관리자 API 실행 분리](adr/0003-api-entrypoints.md)
- [0004. 맥 전용 couple 인프라와 배포 실행기](adr/0004-couple-onprem.md)
- [0005. API별 Cloudflare Worker 분리](adr/0005-api-workers.md)
- [0006. 홈 API 계약 선고정 및 Figma 디자인 토큰 정렬](adr/0006-home-api-contract-and-token-alignment.md)
- [0007. GitHub Actions 워크플로 보안 규칙과 zizmor 게이트](adr/0007-ci-workflow-security.md)
- [0008. 로그인 전 X-User-Id 헤더로 사용자 식별](adr/0008-temporary-user-header.md)
