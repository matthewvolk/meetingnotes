import { sqliteTable, text, integer } from "drizzle-orm/sqlite-core";

export const meetings = sqliteTable("meetings", {
  id: text("id").primaryKey(),
  title: text("title").notNull(),
  createdAt: text("created_at").notNull(),
  durationSec: integer("duration_sec").notNull(),
  audioKey: text("audio_key"),
  transcriptText: text("transcript_text"),
  summaryOverview: text("summary_overview"),
  summaryActionItems: text("summary_action_items"), // JSON string
  summaryKeyPoints: text("summary_key_points"), // JSON string
  summaryRawMarkdown: text("summary_raw_markdown"),
  status: text("status").notNull().default("processing"),
  shareId: text("share_id"),
  aiModel: text("ai_model"),
  aiTokenUsage: text("ai_token_usage"), // JSON string
});

export const shareNotes = sqliteTable("share_notes", {
  shareId: text("share_id").primaryKey(),
  meetingId: text("meeting_id")
    .notNull()
    .references(() => meetings.id),
  title: text("title").notNull(),
  createdAt: text("created_at").notNull(),
  summaryMarkdown: text("summary_markdown"),
  transcriptText: text("transcript_text"),
  revokedAt: text("revoked_at"),
});
