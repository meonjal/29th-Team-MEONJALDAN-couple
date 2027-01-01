SET LOCAL lock_timeout = '5s';
--> statement-breakpoint
SET LOCAL statement_timeout = '30s';
--> statement-breakpoint
CREATE TABLE "emotions" (
	"id" uuid PRIMARY KEY NOT NULL,
	"couple_id" uuid NOT NULL,
	"sender_id" uuid NOT NULL,
	"receiver_id" uuid NOT NULL,
	"type" text NOT NULL,
	"reply_to_id" uuid,
	"created_at" timestamp with time zone DEFAULT now() NOT NULL,
	"read_at" timestamp with time zone,
	CONSTRAINT "emotions_type_check" CHECK ("emotions"."type" IN ('LOVE', 'MISS_YOU', 'SORRY', 'UPSET'))
);
--> statement-breakpoint
CREATE INDEX "emotions_couple_receiver_created_at_idx" ON "emotions" USING btree ("couple_id","receiver_id","created_at" DESC NULLS LAST);--> statement-breakpoint
CREATE INDEX "emotions_couple_sender_created_at_idx" ON "emotions" USING btree ("couple_id","sender_id","created_at" DESC NULLS LAST);
