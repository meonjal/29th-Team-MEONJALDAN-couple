# 0007. GitHub Actions 워크플로 보안 규칙과 zizmor 게이트

- **상태**: 채택됨
- **날짜**: 2026-12-21
- **관련 문서**: [GitHub Actions와 배포](../deployment.md), [CI 워크플로](../../.github/workflows/ci.yml)

## 배경

이 레포는 공개(public) 저장소이며, CI·CD 파이프라인에서 `MIXPANEL_TOKEN`, `GITHUB_TOKEN`, GHCR 배포 권한 및 온프레미스 self-hosted 배포 러너(`couple-deploy`)를 사용한다.
공개 저장소는 외부 포크 PR이나 외부 GitHub Action 태그 탈취(공급망 공격)로 시크릿·배포 러너가 노출될 위험이 크다.
이를 자동으로 막기 위해 `CI/main` 잡에 GitHub Actions 전용 정적 보안 분석기 `zizmor` 게이트를 두고 있다.

## 결정

1. **외부 액션은 40자리 커밋 SHA로 고정한다.**
   - `@v4`, `@v5` 같은 가변 태그 대신 불변 커밋 SHA를 사용하고, 사람이 읽을 수 있도록 줄 끝 주석으로 버전을 병기한다.
   - 예: `uses: actions/checkout@fbc6f3992d24b796d5a048ff273f7fcc4a7b6c09 # v5.1.0`
   - 버전 갱신은 Dependabot PR로 관리한다.
2. **최소 권한(`permissions`)을 명시한다.**
   - 모든 워크플로(재사용 워크플로 `workflow_call` 포함) 최상단에 `permissions: {}` 또는 필요한 최소 읽기 권한을 선언하고, 쓰기 권한은 해당 잡(job)에만 국한한다.
   - 체크아웃 시 `persist-credentials: false`를 기본으로 사용한다.
3. **`zizmor` 예외(`# zizmor: ignore[...]`)는 실제 안전 가드와 사유를 함께 남긴다.**
   - `backend-cd.yml`의 `workflow_run` 트리거(`dangerous-triggers`): `resolve-image`와 `verify-external` 양쪽에 `main` 브랜치, `push` 이벤트, 동일 저장소(`head_repository.full_name == github.repository`) 조건을 강제해 포크 PR 실행을 차단한 상태에서 예외를 명시한다.
   - `backend-ci.yml`, `ci.yml`의 로컬 재사용 워크플로(`self-repository`): GitHub Actions 표준 문법인 `uses: ./.github/workflows/...`에 대한 `zizmor`의 `low` 경고이므로 예외를 명시한다.

## 결과

- 신규 워크플로나 외부 액션을 추가할 때 `zizmor`가 태그 미고정·과도한 권한·인젝션 위험을 PR 단계에서 즉시 차단한다.
- 팀원이 워크플로를 수정할 때 SHA 고정 및 예외 주석의 맥락을 일관되게 유지할 수 있다.
