SET LOCAL lock_timeout = '5s';
--> statement-breakpoint
SET LOCAL statement_timeout = '30s';
--> statement-breakpoint

COMMENT ON TABLE public.couples IS '커플 연결 단위. 로그인 전에는 개발 시드로만 채운다(ADR 0008)';
--> statement-breakpoint
COMMENT ON COLUMN public.couples."id" IS '커플 UUID';
--> statement-breakpoint
COMMENT ON TABLE public.users IS '앱 사용자. 로그인 전에는 X-User-Id 헤더 값과 대조한다(ADR 0008)';
--> statement-breakpoint
COMMENT ON COLUMN public.users."id" IS '사용자 UUID. 로그인 전에는 X-User-Id 헤더 값';
--> statement-breakpoint
COMMENT ON COLUMN public.users."couple_id" IS '연결된 커플 UUID. 연결 전에는 NULL';
--> statement-breakpoint
COMMENT ON COLUMN public.users."name" IS '상대에게 보이는 이름';
--> statement-breakpoint
COMMENT ON TABLE public.questions IS '오늘의 질문 원본. seq 순서대로 커플에게 낸다';
--> statement-breakpoint
COMMENT ON COLUMN public.questions."id" IS '질문 UUID';
--> statement-breakpoint
COMMENT ON COLUMN public.questions."seq" IS '출제 순서(1부터, 중복 없음)';
--> statement-breakpoint
COMMENT ON COLUMN public.questions."content" IS '질문 본문';
--> statement-breakpoint
COMMENT ON TABLE public.couple_questions IS '커플에게 하루 하나씩 배정한 질문';
--> statement-breakpoint
COMMENT ON COLUMN public.couple_questions."id" IS '배정 UUID';
--> statement-breakpoint
COMMENT ON COLUMN public.couple_questions."couple_id" IS '질문을 받은 커플 UUID';
--> statement-breakpoint
COMMENT ON COLUMN public.couple_questions."number" IS '그 커플이 받은 n번째 질문(1부터)';
--> statement-breakpoint
COMMENT ON COLUMN public.couple_questions."question_id" IS '배정한 질문 UUID';
--> statement-breakpoint
COMMENT ON COLUMN public.couple_questions."assigned_on" IS '배정한 날짜(KST)';
--> statement-breakpoint
COMMENT ON TABLE public.question_answers IS '배정된 질문에 답한 사용자. 답변 저장 API 전까지 시드로만 채운다';
--> statement-breakpoint
COMMENT ON COLUMN public.question_answers."couple_question_id" IS '답한 배정 질문 UUID';
--> statement-breakpoint
COMMENT ON COLUMN public.question_answers."user_id" IS '답한 사용자 UUID';
