import { Hono } from "hono";
import { cors } from "hono/cors";
import { drizzle } from "drizzle-orm/d1";
import { eq } from "drizzle-orm";
import { meetings } from "./db/schema";
import { transcribe, summarize } from "./lib/openai";
import meetingsRoutes from "./routes/meetings";
import shareRoutes from "./routes/share";
import type { Env } from "./types";

const app = new Hono<Env>();

// CORS for iOS app
app.use("*", cors());

// Health check
app.get("/", (c) => c.json({ status: "ok", service: "meetingnotes-api" }));

// Meeting CRUD
app.route("/api/meetings", meetingsRoutes);

// Transcribe a meeting's audio
app.post("/api/meetings/:id/transcribe", async (c) => {
  const db = drizzle(c.env.DB);
  const meetingId = c.req.param("id");

  const [meeting] = await db
    .select()
    .from(meetings)
    .where(eq(meetings.id, meetingId));

  if (!meeting) {
    return c.json({ error: "Meeting not found" }, 404);
  }

  if (!meeting.audioKey) {
    return c.json({ error: "No audio file for this meeting" }, 400);
  }

  try {
    // Fetch audio from R2
    const audioObj = await c.env.AUDIO_BUCKET.get(meeting.audioKey);
    if (!audioObj) {
      return c.json({ error: "Audio file not found in storage" }, 404);
    }

    const audioBuffer = await audioObj.arrayBuffer();
    const mimeType = audioObj.httpMetadata?.contentType || "audio/mp4";

    // Transcribe via Whisper
    const result = await transcribe(c.env.OPENAI_API_KEY, audioBuffer, mimeType);

    // Store transcript
    await db
      .update(meetings)
      .set({ transcriptText: result.text })
      .where(eq(meetings.id, meetingId));

    return c.json({ transcript: result.text });
  } catch (err) {
    const message = err instanceof Error ? err.message : "Transcription failed";
    await db
      .update(meetings)
      .set({ status: "error" })
      .where(eq(meetings.id, meetingId));
    return c.json({ error: message }, 500);
  }
});

// Summarize a meeting's transcript
app.post("/api/meetings/:id/summarize", async (c) => {
  const db = drizzle(c.env.DB);
  const meetingId = c.req.param("id");

  const [meeting] = await db
    .select()
    .from(meetings)
    .where(eq(meetings.id, meetingId));

  if (!meeting) {
    return c.json({ error: "Meeting not found" }, 404);
  }

  if (!meeting.transcriptText) {
    return c.json({ error: "No transcript available — transcribe first" }, 400);
  }

  try {
    const result = await summarize(c.env.OPENAI_API_KEY, meeting.transcriptText);

    await db
      .update(meetings)
      .set({
        summaryOverview: result.overview,
        summaryActionItems: JSON.stringify(result.actionItems),
        summaryKeyPoints: JSON.stringify(result.keyPoints),
        summaryRawMarkdown: result.rawMarkdown,
        status: "ready",
        aiModel: "gpt-4o-mini",
        aiTokenUsage: result.usage ? JSON.stringify(result.usage) : null,
      })
      .where(eq(meetings.id, meetingId));

    return c.json({
      overview: result.overview,
      actionItems: result.actionItems,
      keyPoints: result.keyPoints,
      rawMarkdown: result.rawMarkdown,
    });
  } catch (err) {
    const message = err instanceof Error ? err.message : "Summarization failed";
    await db
      .update(meetings)
      .set({ status: "error" })
      .where(eq(meetings.id, meetingId));
    return c.json({ error: message }, 500);
  }
});

// Share routes (POST /api/meetings/:id/share + GET /s/:shareId)
app.route("/api", shareRoutes);
app.route("", shareRoutes);

export default app;
