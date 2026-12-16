CREATE TABLE "samples" (
	"id" uuid PRIMARY KEY NOT NULL,
	"name" text NOT NULL,
	CONSTRAINT "samples_name_check" CHECK (length("samples"."name") <= 100),
	CONSTRAINT "samples_name_check1" CHECK (length(trim("samples"."name")) > 0)
);
