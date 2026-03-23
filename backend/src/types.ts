export type Env = {
  Bindings: {
    DB: D1Database;
    AUDIO_BUCKET: R2Bucket;
    OPENAI_API_KEY: string;
    ENVIRONMENT: string;
  };
};

export type MeetingStatus = "processing" | "ready" | "error";

export type MeetingRow = {
  id: string;
  title: string;
  createdAt: string;
  durationSec: number;
  audioKey: string | null;
  transcriptText: string | null;
  summaryOverview: string | null;
  summaryActionItems: string | null;
  summaryKeyPoints: string | null;
  summaryRawMarkdown: string | null;
  status: MeetingStatus;
  shareId: string | null;
  aiModel: string | null;
  aiTokenUsage: string | null;
};

export type ShareNoteRow = {
  shareId: string;
  meetingId: string;
  title: string;
  createdAt: string;
  summaryMarkdown: string | null;
  transcriptText: string | null;
  revokedAt: string | null;
};
