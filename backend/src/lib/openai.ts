import OpenAI from "openai";

const SUMMARY_SYSTEM_PROMPT = `You are a meeting notes assistant. Given a meeting transcript, produce a structured summary in Markdown with exactly these sections:

## Overview
A concise 3-6 sentence summary of the meeting.

## Action Items
- [ ] Each action item as a checkbox bullet
- [ ] Include the owner name if mentioned (e.g., "- [ ] @John: Follow up on budget")
- [ ] Include due dates if mentioned

## Key Points
- Important decisions, insights, or topics discussed as bullet points

Be precise. Extract every action item mentioned. Do not fabricate information not present in the transcript.`;

export async function transcribe(
  apiKey: string,
  audioBuffer: ArrayBuffer,
  mimeType: string
): Promise<{ text: string; usage?: { totalTokens: number } }> {
  const openai = new OpenAI({ apiKey });

  // Convert ArrayBuffer to File for the API
  const file = new File([audioBuffer], "audio.m4a", { type: mimeType });

  const response = await openai.audio.transcriptions.create({
    model: "whisper-1",
    file,
  });

  return { text: response.text };
}

export type SummaryResult = {
  overview: string;
  actionItems: string[];
  keyPoints: string[];
  rawMarkdown: string;
  usage?: { prompt: number; completion: number; total: number };
};

export async function summarize(
  apiKey: string,
  transcript: string
): Promise<SummaryResult> {
  const openai = new OpenAI({ apiKey });

  const response = await openai.chat.completions.create({
    model: "gpt-4o-mini",
    messages: [
      { role: "system", content: SUMMARY_SYSTEM_PROMPT },
      { role: "user", content: transcript },
    ],
    temperature: 0.3,
  });

  const rawMarkdown = response.choices[0]?.message?.content || "";
  const usage = response.usage
    ? {
        prompt: response.usage.prompt_tokens,
        completion: response.usage.completion_tokens,
        total: response.usage.total_tokens,
      }
    : undefined;

  // Parse sections from markdown
  const overview = extractSection(rawMarkdown, "Overview");
  const actionItems = extractBullets(rawMarkdown, "Action Items");
  const keyPoints = extractBullets(rawMarkdown, "Key Points");

  return { overview, actionItems, keyPoints, rawMarkdown, usage };
}

function extractSection(markdown: string, heading: string): string {
  const regex = new RegExp(
    `## ${heading}\\s*\\n([\\s\\S]*?)(?=\\n## |$)`,
    "i"
  );
  const match = markdown.match(regex);
  return match ? match[1].trim() : "";
}

function extractBullets(markdown: string, heading: string): string[] {
  const section = extractSection(markdown, heading);
  if (!section) return [];
  return section
    .split("\n")
    .map((line) => line.replace(/^[-*]\s*(\[.\]\s*)?/, "").trim())
    .filter(Boolean);
}
