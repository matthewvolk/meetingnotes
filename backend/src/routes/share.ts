import { Hono } from "hono";
import { drizzle } from "drizzle-orm/d1";
import { eq } from "drizzle-orm";
import { meetings, shareNotes } from "../db/schema";
import { renderSharePage } from "../lib/html";
import type { Env } from "../types";

const app = new Hono<Env>();

// Create a share link for a meeting
app.post("/meetings/:id/share", async (c) => {
  const db = drizzle(c.env.DB);
  const meetingId = c.req.param("id");

  const [meeting] = await db
    .select()
    .from(meetings)
    .where(eq(meetings.id, meetingId));

  if (!meeting) {
    return c.json({ error: "Meeting not found" }, 404);
  }

  // Check if already shared
  if (meeting.shareId) {
    const url = new URL(c.req.url);
    const shareUrl = `${url.origin}/s/${meeting.shareId}`;
    return c.json({ shareId: meeting.shareId, shareUrl });
  }

  const shareId = crypto.randomUUID();
  const now = new Date().toISOString();

  await db.insert(shareNotes).values({
    shareId,
    meetingId: meeting.id,
    title: meeting.title,
    createdAt: now,
    summaryMarkdown: meeting.summaryRawMarkdown,
    transcriptText: meeting.transcriptText,
  });

  await db
    .update(meetings)
    .set({ shareId })
    .where(eq(meetings.id, meetingId));

  const url = new URL(c.req.url);
  const shareUrl = `${url.origin}/s/${shareId}`;

  return c.json({ shareId, shareUrl }, 201);
});

// Revoke a share link
app.delete("/meetings/:id/share", async (c) => {
  const db = drizzle(c.env.DB);
  const meetingId = c.req.param("id");

  const [meeting] = await db
    .select()
    .from(meetings)
    .where(eq(meetings.id, meetingId));

  if (!meeting || !meeting.shareId) {
    return c.json({ error: "No share link found" }, 404);
  }

  await db
    .update(shareNotes)
    .set({ revokedAt: new Date().toISOString() })
    .where(eq(shareNotes.shareId, meeting.shareId));

  await db
    .update(meetings)
    .set({ shareId: null })
    .where(eq(meetings.id, meetingId));

  return c.json({ ok: true });
});

// Public share page
app.get("/s/:shareId", async (c) => {
  const db = drizzle(c.env.DB);
  const shareId = c.req.param("shareId");

  const [note] = await db
    .select()
    .from(shareNotes)
    .where(eq(shareNotes.shareId, shareId));

  if (!note || note.revokedAt) {
    return c.html(
      "<html><body><h1>Not found</h1><p>This share link is invalid or has been revoked.</p></body></html>",
      404
    );
  }

  const html = renderSharePage({
    title: note.title,
    createdAt: note.createdAt,
    summaryMarkdown: note.summaryMarkdown,
    transcriptText: note.transcriptText,
  });

  return c.html(html);
});

export default app;
