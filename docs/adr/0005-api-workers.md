# 0005. API별 Cloudflare Worker 분리

## 배경

[맥 전용 인프라](0004-couple-onprem.md)의 사용자 전용 Worker는 Swagger를 전달하지 않는다. API별로 문서와 배포 대상을 식별하고 독립적으로 검증할 수 있도록 서비스 이름을 주소에 사용한다.

## 결정

Worker마다 전용 VPC 서비스 하나만 연결한다. 맥의 기존 관리형 Tunnel과 Docker 네트워크를 재사용한다. PostgreSQL은 VPC 서비스에 등록하지 않는다. 두 서버는 공통 접두사 `/api`를 유지한다. 관리자 인증이 구현되기 전까지 관리자 Worker는 상태 확인과 문서 조회만 허용한다. 기존 사용자 전용 Worker는 새 주소 검증 후 폐기한다. 문서와 정적 파일은 지정된 경로의 GET과 HEAD만 전달한다.

## 결과

[운영 안내](../deployment.md)에 따라 각 Worker를 독립적으로 배포하고 응답 헤더와 OpenAPI 제목을 검사한다. 공통 전달 코드가 변경되면 사용하는 모든 Worker를 배포한다. Tunnel 장애는 연결된 모든 서비스에 영향을 준다. main 자동 배포 후 GitHub 호스팅 러너에서 두 외부 API의 배포 커밋과 Swagger 화면을 검증한다. 검증 실패 시 컨테이너를 유지하고 Backend CD를 실패로 표시한다.
