# GitHub Actions와 배포

PR과 main push에서는 기존 CI가 문서, 포맷, 생성물, SQL, Nx affected와 E2E를 검사한다. Frontend CI는 수동으로 Expo 번들과 모바일·API 클라이언트를 검증한다. 이 저장소에는 Vercel 배포 대상이 없다.

## 백엔드 배포 순서

1. main에서 Backend CI를 수동 실행한다. PostgreSQL 17에서 마이그레이션 재실행과 sample 등록·조회를 확인한다. 검증된 번들로 ARM64 이미지를 GHCR에 게시하고 헬스 체크 후 다이제스트를 아티팩트에 기록한다.
2. main에서 Backend CD를 수동 실행하고 위 실행의 ID를 `ci_run_id`에 입력한다. 성공한 같은 저장소의 main Backend CI인지, 커밋과 이미지 경로가 일치하는지 검사한다.
3. SSH 수신기가 지정된 이미지로 DB 마이그레이션을 먼저 실행한다. 성공하면 API 컨테이너를 교체하고 헬스 체크를 기다린다. 새 버전에서 문제가 생기면 스키마 호환성을 확인한 후 이전 CI 실행 ID로 다시 배포한다. DB 변경은 자동으로 되돌리지 않는다.

## 최초 준비

- ARM64 서버에 Docker Compose와 접근 가능한 PostgreSQL 17을 준비한다. 서버에 [수신 스크립트](../tools/scripts/receive-couple-ssh.sh)와 [배포 Compose](../infra/compose.deploy.yaml)를 저장소와 같은 상대 경로로 설치한다. 호스트의 기본 Docker 엔진을 사용한다.
- 서버의 `infra/backend.env`에는 `DATABASE_URL`과 선택 사항인 `READ_DATABASE_URL`을, `infra/migration.env`에는 `MIGRATION_DATABASE_URL`만 둔다. 파일 권한은 600으로 설정한다. 앱 계정에는 필요한 테이블 읽기·쓰기 권한을 부여한다. API는 호스트의 `127.0.0.1:8081`에서 확인한다. sample 경로는 인증 없는 예제이므로 외부 공개 전에 접근을 제한한다.
- 전용 공개 키에 `restrict,command="/절대경로/tools/scripts/receive-couple-ssh.sh"`를 붙여 서버의 authorized_keys에 등록한다. GitHub Actions의 `COUPLE_SSH_KEY` 시크릿과 일치해야 한다. 변수 `COUPLE_SSH_HOST`에는 user@host를, `COUPLE_SSH_KNOWN_HOSTS`에는 검증한 호스트 키 행을 넣는다. production 환경은 main으로 제한한다.
- Tailscale 사용 시 변수 `TS_OAUTH_CLIENT_ID`, 시크릿 `TS_OAUTH_SECRET`과 `tag:couple-ci`의 SSH 접근을 설정한다.

## 로컬 이미지 검증

```sh
pnpm nx build backend
docker build -t couple-backend:ci .
bash tools/scripts/test-backend-image.sh couple-backend:ci
```
