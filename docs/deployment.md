# GitHub Actions와 배포

PR과 main push에서는 기존 CI가 문서, 포맷, 생성물, SQL, Nx affected와 E2E를 검사한다. Frontend CI는 수동으로 Expo 번들과 모바일·API 클라이언트를 검증한다. 이 저장소에는 Vercel 배포 대상이 없다.

## 백엔드 배포 순서

1. main에서 Backend CI의 `user-api`, `admin-api` 중 하나 이상을 선택한다. PostgreSQL 17에서 마이그레이션 재실행, 이력 불일치 거부, DB 준비 상태와 배포 커밋을 확인한다. sample 등록·조회는 E2E에서 검증하며 운영 이미지에서는 404를 확인한다. 검증된 번들로 ARM64 이미지를 GHCR에 게시하고 헬스 체크 후 다이제스트를 아티팩트에 기록한다.
2. main에서 Backend CD로 배포할 API를 선택하고 위 실행의 ID를 `ci_run_id`에 입력한다. 성공한 같은 저장소의 main Backend CI인지, 선택한 모든 API의 커밋과 이미지 경로가 일치하는지 검사한다. CI에서 생성하지 않은 API를 선택하면 배포가 시작되지 않는다.
3. 두 API를 선택하면 순차 배포한다. SSH 수신기가 이미지 이름에서 대상을 확인하고 각 이미지로 DB 마이그레이션을 먼저 실행한다. 성공하면 API 컨테이너를 교체하고 `/api/ready`가 성공할 때까지 기다린다. 이전 CI 실행 ID로 재배포할 때도 DB 이력이 이미지와 일치해야 한다. 적용된 SQL의 해시가 다르거나 DB에 더 많은 마이그레이션이 있으면 교체 전에 중단한다. DB 변경은 자동으로 되돌리지 않는다.

## 최초 준비

- ARM64 서버에 Docker Compose와 접근 가능한 PostgreSQL 17을 준비한다. 서버에 [수신 스크립트](../tools/scripts/receive-couple-ssh.sh)와 [배포 Compose](../infra/compose.deploy.yaml)를 저장소와 같은 상대 경로로 설치한다. 호스트의 기본 Docker 엔진을 사용한다.
- 서버의 `infra/backend.env`와 `infra/migration.env`에 같은 `PGHOST`, `PGPORT`, `PGDATABASE`를 지정하고, `PGUSER`에는 각각 앱 계정과 DDL 권한이 있는 마이그레이션 계정을 넣는다. 앱 계정에는 필요한 테이블 읽기·쓰기 권한을 부여한다.
- 각 비밀번호를 서버의 `infra/service-password`와 `infra/migration-password`에 한 줄씩 저장한다. 앱 비밀번호는 Compose secret으로 마운트하므로 컨테이너의 node 사용자(UID 1000)가 읽을 수 있어야 한다. 마이그레이션 비밀번호는 SSH 수신기만 읽고 표준 입력으로 전달한다. 파일은 저장소에 커밋하지 않는다.
- 수신기는 user-api를 `couple-user-api` 프로젝트의 `127.0.0.1:8081`에, admin-api를 `couple-admin-api` 프로젝트의 `127.0.0.1:8082`에 배포한다. 각 포트의 `/api/test`에서 커밋과 `X-Couple-Service`를 확인한다. 외부 라우팅은 분리하고 관리자 API의 접근 범위를 제한한다.
- 전용 공개 키에 `restrict,command="/절대경로/tools/scripts/receive-couple-ssh.sh"`를 붙여 서버의 authorized_keys에 등록한다. GitHub Actions의 `COUPLE_SSH_KEY` 시크릿과 일치해야 한다. 변수 `COUPLE_SSH_HOST`에는 user@host를, `COUPLE_SSH_KNOWN_HOSTS`에는 검증한 호스트 키 행을 넣는다. production 환경은 main으로 제한한다.
- Tailscale 사용 시 변수 `TS_OAUTH_CLIENT_ID`, 시크릿 `TS_OAUTH_SECRET`과 `tag:couple-ci`의 SSH 접근을 설정한다.

## 로컬 이미지 검증

```sh
TARGET=all bash tools/scripts/verify-api-images.sh  # user-api 또는 admin-api만 지정해도 된다
```
