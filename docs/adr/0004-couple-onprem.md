# 0004. 맥 전용 couple 인프라와 배포 실행기

- 상태: 승인
- 날짜: 2026-12-16

## 배경

동일한 맥에서 cosmetic이 Docker Desktop과 PostgreSQL 17을 운영한다. couple의 기존 배포 포트는 cosmetic과 충돌하고 GitHub 호스팅 실행기에서 맥까지 SSH 네트워크 연결이 준비되지 않았다. 요구 범위는 맥 내부 접속과 CI/CD이다.

## 결정

Docker Desktop ARM64와 GHCR 이미지 검증 절차를 유지한다. couple 전용 PostgreSQL 컨테이너, 볼륨, 네트워크, 비밀번호와 계정을 만든다. Docker Desktop에서 세 서비스를 함께 관리하도록 하나의 Compose 프로젝트 `couple`에 `admin-api`, `user-api`, `postgres`를 둔다. 기존 DB 볼륨과 네트워크는 외부 리소스로 재사용하여 프로젝트 이름 변경으로 데이터가 초기화되지 않게 한다. 사용자·관리자 API는 8083·8084, DB는 5433의 루프백 주소만 공개한다. Cloudflare 관리형 Tunnel과 Worker로 사용자 API만 외부에 연결한다. 관리자 API와 DB는 맥 내부에서만 접근한다.

CI와 이미지 게시를 GitHub 호스팅 실행기에서 수행하고 맥의 전용 repository runner에서 배포한다. 배포는 성공한 main Backend CI의 아티팩트에서 검증한 이미지 다이제스트만 허용한다. 맥 실행기는 소스를 체크아웃하지 않고 수동 설치한 배포기를 실행한다. production 환경은 main만 허용한다. main push의 전체 CI가 성공하면 같은 실행 안에서 두 API 이미지를 검증·게시하고, 전체 성공 이벤트로 맥 배포를 자동 실행한다. 자동 배포는 최신 main 커밋만 허용하며 수동 재배포는 기존 실행 ID로 유지한다.

## 결과

cosmetic의 컨테이너와 데이터를 변경하지 않고 두 서비스를 함께 운영한다. DB 마이그레이션 실패는 교체 전에 중단하고 API 교체 실패는 이전 이미지로 복구한다. DB 변경은 되돌리지 않는다. 실행기와 Docker Desktop은 맥 사용자의 로그인 세션이 필요하다. 운영 파일 갱신은 검토 후 설치기를 다시 실행해야 한다.
