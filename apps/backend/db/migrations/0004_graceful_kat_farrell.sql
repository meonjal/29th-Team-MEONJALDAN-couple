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
