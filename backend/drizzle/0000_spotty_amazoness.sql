CREATE TABLE `meetings` (
	`id` text PRIMARY KEY NOT NULL,
	`title` text NOT NULL,
	`created_at` text NOT NULL,
	`duration_sec` integer NOT NULL,
	`audio_key` text,
	`transcript_text` text,
	`summary_overview` text,
	`summary_action_items` text,
	`summary_key_points` text,
	`summary_raw_markdown` text,
	`status` text DEFAULT 'processing' NOT NULL,
	`share_id` text,
	`ai_model` text,
	`ai_token_usage` text
);
--> statement-breakpoint
CREATE TABLE `share_notes` (
	`share_id` text PRIMARY KEY NOT NULL,
	`meeting_id` text NOT NULL,
	`title` text NOT NULL,
	`created_at` text NOT NULL,
	`summary_markdown` text,
	`transcript_text` text,
	`revoked_at` text,
	FOREIGN KEY (`meeting_id`) REFERENCES `meetings`(`id`) ON UPDATE no action ON DELETE no action
);
