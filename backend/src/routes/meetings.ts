import { Hono } from "hono";
import { drizzle } from "drizzle-orm/d1";
import { eq, desc } from "drizzle-orm";
import { meetings } from "../db/schema";
import type { Env } from "../types";

const app = new Hono<Env>();

// List all meetings (newest first)
app.get("/", async (c) => {
  const db = drizzle(c.env.DB);
  const rows = await db.select().from(meetings).orderBy(desc(meetings.createdAt));
  return c.json(rows);
});

// Get a single meeting
app.get("/:id", async (c) => {
  const db = drizzle(c.env.DB);
  const [meeting] = await db
    .select()
    .from(meetings)
    .where(eq(meetings.id, c.req.param("id")));

  if (!meeting) {
    return c.json({ error: "Meeting not found" }, 404);
  }

  return c.json(meeting);
});

// Create a meeting (multipart: audio file + title + duration)
app.post("/", async (c) => {
  const formData = await c.req.formData();
  const audioFile = formData.get("audio") as File | null;
  const title = (formData.get("title") as string) || new Date().toLocaleString();
  const durationSec = parseInt((formData.get("duration") as string) || "0", 10);

  if (!audioFile) {
    return c.json({ error: "Audio file is required" }, 400);
  }

  const id = crypto.randomUUID();
  const audioKey = `meetings/${id}/audio.m4a`;

  // Store audio in R2
  const audioBuffer = await audioFile.arrayBuffer();
  await c.env.AUDIO_BUCKET.put(audioKey, audioBuffer, {
    httpMetadata: { contentType: audioFile.type || "audio/mp4" },
  });

  // Create meeting row
  const db = drizzle(c.env.DB);
  const now = new Date().toISOString();
  await db.insert(meetings).values({
    id,
    title,
    createdAt: now,
    durationSec,
    audioKey,
    status: "processing",
  });

  const [meeting] = await db.select().from(meetings).where(eq(meetings.id, id));
  return c.json(meeting, 201);
});

// Delete a meeting
app.delete("/:id", async (c) => {
  const db = drizzle(c.env.DB);
  const [meeting] = await db
    .select()
    .from(meetings)
    .where(eq(meetings.id, c.req.param("id")));

  if (!meeting) {
    return c.json({ error: "Meeting not found" }, 404);
  }

  // Delete audio from R2
  if (meeting.audioKey) {
    await c.env.AUDIO_BUCKET.delete(meeting.audioKey);
  }

  await db.delete(meetings).where(eq(meetings.id, c.req.param("id")));
  return c.json({ ok: true });
});

export default app;
