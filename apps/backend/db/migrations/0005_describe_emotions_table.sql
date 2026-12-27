SET LOCAL lock_timeout = '5s';
--> statement-breakpoint
SET LOCAL statement_timeout = '30s';
--> statement-breakpoint

COMMENT ON TABLE public.emotions IS '커플 사이에 주고받은 마음(감정) 기록';
--> statement-breakpoint
COMMENT ON COLUMN public.emotions."id" IS '감정 전송 UUID';
--> statement-breakpoint
COMMENT ON COLUMN public.emotions."couple_id" IS '감정을 주고받은 커플 UUID';
--> statement-breakpoint
COMMENT ON COLUMN public.emotions."sender_id" IS '마음을 보낸 사용자 UUID';
--> statement-breakpoint
COMMENT ON COLUMN public.emotions."receiver_id" IS '마음을 받는 상대 사용자 UUID';
--> statement-breakpoint
COMMENT ON COLUMN public.emotions."type" IS '감정 종류(LOVE, MISS_YOU, SORRY, UPSET)';
--> statement-breakpoint
COMMENT ON COLUMN public.emotions."reply_to_id" IS '답장 대상 원본 감정 UUID. 새 전송이면 NULL';
--> statement-breakpoint
COMMENT ON COLUMN public.emotions."created_at" IS '감정 전송 시각(UTC)';
--> statement-breakpoint
COMMENT ON COLUMN public.emotions."read_at" IS '상대가 감정을 확인하거나 답장한 시각(UTC). 미확인이면 NULL';
