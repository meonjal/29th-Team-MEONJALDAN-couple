CREATE TABLE "couple_questions" (
	"id" uuid PRIMARY KEY NOT NULL,
	"couple_id" uuid NOT NULL,
	"number" bigint NOT NULL,
	"question_id" uuid NOT NULL,
	"assigned_on" date NOT NULL,
	CONSTRAINT "couple_questions_couple_id_assigned_on_key" UNIQUE("couple_id","assigned_on"),
	CONSTRAINT "couple_questions_couple_id_number_key" UNIQUE("couple_id","number"),
	CONSTRAINT "couple_questions_number_check" CHECK ("couple_questions"."number" > 0)
);
--> statement-breakpoint
CREATE TABLE "couples" (
	"id" uuid PRIMARY KEY NOT NULL
);
--> statement-breakpoint
CREATE TABLE "question_answers" (
	"couple_question_id" uuid NOT NULL,
	"user_id" uuid NOT NULL,
	CONSTRAINT "question_answers_pkey" PRIMARY KEY("couple_question_id","user_id")
);
--> statement-breakpoint
CREATE TABLE "questions" (
	"id" uuid PRIMARY KEY NOT NULL,
	"seq" bigint NOT NULL,
	"content" text NOT NULL,
	CONSTRAINT "questions_seq_key" UNIQUE("seq"),
	CONSTRAINT "questions_seq_check" CHECK ("questions"."seq" > 0),
	CONSTRAINT "questions_content_check" CHECK (length(trim("questions"."content")) > 0)
);
--> statement-breakpoint
CREATE TABLE "users" (
	"id" uuid PRIMARY KEY NOT NULL,
	"couple_id" uuid,
	"name" text NOT NULL,
	CONSTRAINT "users_name_check" CHECK (length(trim("users"."name")) > 0)
);
