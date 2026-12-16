# 0002. 업무 모듈과 PostgreSQL 영속성

## 결정

[참고 저장소의 sample](https://github.com/meonjal/29th-Team-MEONJALDAN-cosmetic/tree/afa98e8304ea1dc58bf2301d7871bbe6ceaa0924/apps/backend/src/sample)을 바탕으로 [sample 모듈](../../apps/backend/src/sample/sample.module.ts)을 새 업무 구현 예제로 사용한다. presentation은 HTTP 입력을 Command로 바꾸고 Service가 유스케이스를 조율한다. domain은 Nest와 DB를 참조하지 않는다.

변경은 Tx와 CommandPort를 통해 처리하고 조회는 QueryPort에서 화면에 필요한 값을 직접 읽는다. Drizzle과 PostgreSQL 17을 사용하고 쓰기 트랜잭션은 nestjs-cls로 전파한다. 조회와 쓰기는 같은 풀을 사용한다. QueryAdapter는 진행 중인 쓰기 트랜잭션에 참여하지 않아 미커밋 데이터를 볼 수 없다. 변경에 필요한 조회는 같은 쓰기 트랜잭션에 둔다.

## 결과

포트와 어댑터가 늘지만 DB 없이 업무 규칙을 검증할 수 있다. SQL과 Drizzle 메타데이터를 함께 버전 관리하고 배포 전에 별도 계정으로 마이그레이션한다. 자동 동기화는 사용하지 않는다. CI는 Squawk, 스키마 변경 누락 검사, PostgreSQL E2E를 실행한다.

기존 헬스 체크 응답은 유지한다. 참고 저장소의 [sample API 제거](https://github.com/meonjal/29th-Team-MEONJALDAN-cosmetic/pull/15)와 [DB 연결 통합](https://github.com/meonjal/29th-Team-MEONJALDAN-cosmetic/pull/19)을 반영한다. 커플 앱에는 첫 업무 구현의 기준으로 sample 코드와 초기 테이블을 보존하고 라우트는 개발·테스트에서만 등록한다. 운영 준비 여부는 DB 접속 계정과 데이터베이스 이름을 확인하는 `/api/ready`로 판단한다.

## 자동 검증

업무가 늘어도 동일한 계층과 트랜잭션 경계를 유지하기 위해 TypeScript 구문 트리로 의존 방향, 순환 참조, 계약 선언을 검사한다. PostgreSQL 설명은 별도 마이그레이션으로 관리하고 실제 DB의 테이블·컬럼 설명 누락을 검사한다. API 예시는 두 서버의 명세에 대해 검증하되 모바일 배포 계약은 user-api로 한정한다.
