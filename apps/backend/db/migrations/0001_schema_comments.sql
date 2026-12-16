SET LOCAL lock_timeout = '5s';
--> statement-breakpoint
SET LOCAL statement_timeout = '30s';
--> statement-breakpoint

COMMENT ON TABLE public.samples IS '업무 모듈의 등록과 조회를 검증하는 예제 데이터';
--> statement-breakpoint
COMMENT ON COLUMN public.samples."id" IS '등록 시 서버가 발급한 샘플 UUID';
--> statement-breakpoint
COMMENT ON COLUMN public.samples."name" IS '앞뒤 공백을 제거한 샘플 이름(1~100자)';
