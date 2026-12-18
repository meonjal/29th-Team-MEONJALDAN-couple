# GitHub Actions와 배포

PR과 main push에서는 CI가 문서, 포맷, 생성물, SQL, Nx affected와 E2E를 검사한다. Frontend CI는 수동으로 Expo 번들과 모바일·API 클라이언트를 검증한다. 이 저장소에는 Vercel 배포 대상이 없다.

## 맥 전용 인프라

cosmetic과 동일하게 Docker Desktop ARM64, PostgreSQL 17, 검증된 GHCR 이미지와 GitHub Actions를 사용한다. couple의 컨테이너, 네트워크, 볼륨, DB 계정과 비밀번호는 독립적이다. 사용자 API는 [Cloudflare Worker](https://couple-user-api.meonjaldan.workers.dev/api/health)를 통해 HTTPS로 호출할 수 있다.

| 서비스        | 맥 내부 주소              | Compose 프로젝트 |
| ------------- | ------------------------- | ---------------- |
| user-api      | http://127.0.0.1:8083/api | couple           |
| admin-api     | http://127.0.0.1:8084/api | couple           |
| PostgreSQL 17 | 127.0.0.1:5433, DB couple | couple           |

Docker Desktop에서는 `couple` 그룹 하나에 `admin-api`, `user-api`, `postgres`가 표시된다. [Compose 파일](../infra/compose.onprem.yaml) 하나로 관리하며, 마이그레이션은 `migration` 프로필의 임시 컨테이너를 `--rm`으로 실행한다.

DB 영속 볼륨은 기존 `couple-onprem_couple-data`, 네트워크는 `couple-onprem`을 외부 리소스로 그대로 재사용한다. Compose 그룹을 삭제하거나 다시 만들어도 DB 볼륨은 자동 삭제되지 않는다. cosmetic의 8081·8082·5432와 겹치지 않는다. 루트의 개발용 [compose.yaml](../compose.yaml)은 별도 프로젝트 `couple-dev`를 사용한다. 개발 DB도 5433을 사용하므로 이 운영 DB와 동시에 실행하지 않는다.

## API Worker 배포

관리형 Tunnel `couple-onprem` 하나를 유지한다. Worker마다 전용 VPC 서비스 하나만 연결하며, 컨테이너의 DNS 이름으로 전달한다. DB에는 연결하지 않는다.

- [couple-user-api](../infra/worker/user-api/wrangler.toml)는 `user-api:3000`에 연결한다. 기본 주소는 `https://couple-user-api.meonjaldan.workers.dev/api`이다. 기존 `/api/admin` 경로와 하위 경로는 차단한다. [Swagger](https://couple-user-api.meonjaldan.workers.dev/docs), `/docs-json`, `/docs-yaml`을 제공한다.
- [couple-admin-api](../infra/worker/admin-api/wrangler.toml)는 `admin-api:3000`에 연결한다. 기본 주소는 `https://couple-admin-api.meonjaldan.workers.dev/api`이다. `/api/health`, `/api/ready`, `/api/test`와 [Swagger](https://couple-admin-api.meonjaldan.workers.dev/docs), 문서 리소스의 GET·HEAD만 허용한다. 향후 관리자 업무를 노출하기 전에 서버 인증과 권한 검사를 적용하고 허용 경로와 테스트를 함께 수정한다.
- 기존 `couple-onprem` Worker 주소는 폐기한다. 클라이언트는 새 사용자 주소로 전환한다. 같은 이름의 Tunnel과 `couple-user-api` VPC 서비스는 유지한다.

맥의 `~/.config/couple-onprem/tunnel.txt`에 전용 커넥터 토큰만 한 줄로 저장하고 권한을 600으로 둔다. 설치기는 이 파일이 있을 때 [터널 설정](../infra/compose.tunnel.yaml)을 추가해 같은 그룹에 `managed-tunnel`을 실행한다. API 배포 시 터널은 계속 실행된다. 외부 연결을 중단하려면 `docker --context desktop-linux stop couple-managed-tunnel-1`을 실행한다. 토큰 파일이 남아 있으면 설치기 재실행 시 다시 연결된다.

맥 Backend CD와 별도로 Cloudflare 계정에 로그인해 저장소 루트에서 변경한 Worker를 배포한다. 공통 전달 코드를 변경하면 둘 다 배포한다. 검증 스크립트는 외부에서 서비스 헤더, 문서 제목, 상태와 차단 경로를 확인한다.

```sh
node --test infra/worker/index.test.mjs
wrangler deploy --config infra/worker/user-api/wrangler.toml
wrangler deploy --config infra/worker/admin-api/wrangler.toml
node tools/scripts/verify-couple-worker.mjs user-api
node tools/scripts/verify-couple-worker.mjs admin-api
```

## 최초 준비와 설정 갱신

Docker Desktop이 실행 중인 맥에서 저장소 루트의 다음 명령을 실행한다.

```sh
bash tools/scripts/install-couple-onprem.sh
```

[설치기](../tools/scripts/install-couple-onprem.sh)는 `~/.local/share/couple-onprem`에 Compose와 신뢰하는 배포 스크립트를 복사하고, `~/.config/couple-onprem`에 임의의 DB 비밀번호를 생성한다. 재실행 시 비밀번호와 DB 볼륨을 보존한다. 변경한 운영 스크립트는 검토 후 이 명령으로 다시 설치한다. 기존 DB 비밀번호 회전은 별도 SQL 작업과 파일 갱신이 필요하다. DB 접속 호스트는 Compose 서비스 이름인 `postgres`이다. 두 API 이미지 참조는 설치 경로의 `.env`에 기록하여 그룹 전체를 함께 시작할 수 있다.

앱 계정 `couple_svc`에는 public 스키마의 DML·시퀀스 권한만 부여한다. 초기화와 마이그레이션 계정 `couple_adm`의 비밀번호는 앱에 마운트하지 않는다. 런타임 비밀번호 파일은 node 사용자(UID 1000)가 읽을 수 있도록 444로 복사하며 부모 디렉터리는 700이다. Docker Compose 파일을 일반 출력할 때 비밀 값을 노출하지 않는다.

전용 repository runner `couple-deploy-mac`은 `self-hosted`, `macOS`, `ARM64`, `couple-deploy` 레이블을 사용한다. GitHub 공식 ARM64 runner를 체크섬 확인 후 `~/actions-runner/couple-deploy`에 설치하고 해당 저장소에 등록한다. `./svc.sh install`과 `./svc.sh start`로 macOS 사용자 로그인 시 자동 실행한다. runner를 다른 저장소나 PR 검증에 사용하지 않는다. production 환경의 배포 브랜치는 main만 허용한다. Docker Desktop도 사용자 로그인 후 실행되어 있어야 한다.

기존 `couple-onprem`, `couple-user-api`, `couple-admin-api` 프로젝트에서 이전할 때는 DB를 먼저 백업한다. 기존 API·DB 컨테이너만 제거하고 볼륨과 네트워크는 남긴 뒤 설치기를 실행한다. 기존 `infra/user-api.image`, `infra/admin-api.image` 파일을 유지하면 `.env`에 같은 이미지가 설정된다. 다음 명령으로 두 API를 시작한다.

```sh
docker --context desktop-linux compose -f "$HOME/.local/share/couple-onprem/infra/compose.onprem.yaml" up -d --no-deps --no-build --pull never --wait user-api admin-api
```

## main 머지 후 자동 배포

main push마다 다음 순서로 자동 실행한다. PR 검사에서는 이미지 게시와 맥 배포를 실행하지 않는다.

1. `CI / main`이 문서, 포맷, API 생성물, SQL, Nx affected와 E2E를 검사한다.
2. 성공하면 같은 CI 실행의 `backend` 작업이 재사용 가능한 Backend CI를 호출하여 두 API를 검증한다. PostgreSQL 17에서 마이그레이션 재실행, 이력 불일치 거부, DB 준비 상태와 배포 커밋을 확인한다. sample 등록·조회는 E2E에서 검증하며 운영 이미지에서는 404를 확인한다.
3. 검증된 번들로 두 ARM64 이미지를 GHCR에 게시한다. 게시한 컨테이너의 헬스 체크를 통과한 다이제스트를 같은 CI 실행의 아티팩트에 기록한다. 어느 검사나 이미지 게시라도 실패하면 후속 자동 배포를 실행하지 않는다.
4. 전체 CI 성공을 받은 Backend CD가 같은 저장소의 main push 실행인지 확인하고 두 이미지의 커밋과 경로를 검증한다. 배포 대기 중 main이 더 진행됐으면 오래된 실행을 건너뛰고 최신 main CI의 결과를 기다린다. Backend CD는 실행 단위로 직렬화한다.
5. 전용 맥 runner는 소스 체크아웃 없이 [설치된 배포기](../tools/scripts/deploy-couple-onprem.sh)에 불변 이미지 참조와 일회성 GHCR 토큰만 전달한다. 두 API를 순차 배포하고 로컬 잠금으로 수동 배포와의 충돌도 막는다. SSH나 Tailscale 시크릿은 필요하지 않다.
6. 이미지를 내려받고 DB 마이그레이션을 먼저 실행한다. 실패하면 기존 API를 교체하지 않는다. 성공하면 API를 교체하고 `/api/ready`, `X-Couple-Service`, `/api/test`를 확인한다. 교체 실패 시 이전 API 이미지로 복구하고 실패 상태를 보고한다. DB 변경은 자동으로 되돌리지 않는다.
7. main 자동 배포에서 두 API 교체가 모두 성공하면 Backend CD의 `verify-external` 작업이 GitHub 호스팅 러너에서 두 공개 주소를 병렬로 검사한다. [검증 스크립트](../tools/scripts/verify-couple-worker.mjs)가 상태와 DB 연결, 서비스 헤더, `/api/test`의 CI 커밋 일치, 차단 경로, OpenAPI와 정적 파일을 검사하고 Chrome에서 Swagger 제목과 공통 API 세 개의 렌더링을 확인한다. 한쪽이 실패해도 다른 쪽은 검사한다.
8. 실패한 서비스만 10초 간격으로 총 3회까지 시도한다. 계속 실패하면 Backend CD가 실패한다. 이미 배포한 컨테이너는 유지한다. 해당 서비스 로그에서 실패한 경로와 배포 커밋을 확인하고 Worker 바인딩, Tunnel과 맥의 상태를 점검한다. 수동 단일 서비스 배포는 양쪽 커밋이 다를 수 있어 이 자동 검사를 실행하지 않는다.

## 수동 배포와 재배포

main에서 Backend CI의 `user-api`, `admin-api`를 선택하면 기존처럼 선택한 API를 검증·게시한다. 이 수동 실행은 자동 배포로 이어지지 않는다. 이후 main의 Backend CD에서 API와 성공한 실행 ID인 `ci_run_id`를 입력한다. 자동 CI(main push)의 실행 ID로도 수동 배포할 수 있다. CI에서 생성하지 않은 API를 선택하거나, 성공하지 않은 실행·다른 저장소·다른 워크플로·PR 실행을 지정하면 배포를 거부한다.

수동 재배포는 최신 main 커밋 검사에서 제외하여 이전 이미지로 복구할 수 있다. 다만 DB 이력이 이미지와 일치해야 하며 이미 적용된 SQL 해시가 다르거나 이미지보다 DB에 더 많은 마이그레이션이 있으면 교체 전에 중단한다.

배포한 이미지 다이제스트는 설치 경로의 `infra/user-api.image`, `infra/admin-api.image`에 저장한다. 각 포트의 `/api/test`에서 실제 커밋을 확인한다. 강제 종료로 `.deploy-lock`이 남으면 배포 프로세스가 없는지 확인한 뒤 설치 경로의 잠금 디렉터리를 제거한다.

## 상태 확인과 운영

```sh
docker --context desktop-linux ps --filter name=couple
curl -fsS http://127.0.0.1:8083/api/test
curl -fsS http://127.0.0.1:8084/api/test
docker --context desktop-linux compose -f "$HOME/.local/share/couple-onprem/infra/compose.onprem.yaml" logs --tail 100 postgres
```

컨테이너는 `unless-stopped` 정책으로 Docker 엔진 재시작 시 복구한다. DB 볼륨은 `down -v`로 삭제하지 않는다. PostgreSQL 백업은 별도 안전한 위치로 `pg_dump`를 저장하고 복원 절차를 확인한다. 기존 [SSH 수신기](../tools/scripts/receive-couple-ssh.sh)는 동일한 배포기를 호출하는 호환 경로이며 현재 파이프라인에서 사용하지 않는다.

## 로컬 이미지 검증

```sh
TARGET=all bash tools/scripts/verify-api-images.sh
bash tools/scripts/test-couple-onprem.sh
```
