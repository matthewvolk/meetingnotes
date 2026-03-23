# Meeting Notes

A personal iOS app that records meetings, transcribes them with OpenAI Whisper, and generates structured summaries (overview, action items, key points) using GPT. Meetings can be shared via read-only public links.

## How It Works

1. **Record** — Tap "Start New Meeting" to begin recording audio on your iPhone.
2. **Process** — When you stop recording, the audio is uploaded to the backend, transcribed by Whisper, and summarized by GPT.
3. **Review** — View the summary and full transcript in the app. Edit the meeting title, play back audio.
4. **Share** — Generate a public link to a read-only web page with the summary and transcript.

## Tech Stack

- **iOS app** — Native Swift / SwiftUI with SwiftData for local persistence and AVFoundation for audio recording.
- **Backend** — TypeScript on Cloudflare Workers using [Hono](https://hono.dev) as the web framework.
- **Database** — Cloudflare D1 (serverless SQLite) via [Drizzle ORM](https://orm.drizzle.team).
- **Audio storage** — Cloudflare R2 (private, S3-compatible object storage).
- **AI** — OpenAI API (`whisper-1` for transcription, `gpt-4o-mini` for summarization).

## Prerequisites

- **Xcode** (for building and running the iOS app)
- **Node.js** (for backend development — any recent LTS version)
- **Wrangler CLI** (`npm install -g wrangler`) — Cloudflare's CLI for Workers, D1, and R2
- A **Cloudflare account** with Workers, D1, and R2 enabled
- An **OpenAI API key**

## Running Locally

### Backend

```bash
cd backend
npm install
```

Create a `.dev.vars` file in the `backend/` directory with your OpenAI API key:

```
OPENAI_API_KEY=sk-...
```

Apply database migrations locally, then start the dev server:

```bash
npm run db:migrate:local
npm run dev
```

The backend will be available at `http://localhost:8787`.

### iOS App

Open `ios/MeetingNotes/MeetingNotes.xcodeproj` in Xcode.

Before running, update the backend URL in `ios/MeetingNotes/MeetingNotes/Config.swift` to point at your local or deployed backend:

- **Simulator**: `http://localhost:8787` works directly.
- **Physical device**: Use your Mac's LAN IP (e.g., `http://192.168.1.100:8787`).

Build and run on a simulator or device from Xcode. The app requires microphone permission for recording (the simulator uses a bundled test audio file instead).

## Deploying

### Backend

Make sure you're authenticated with Cloudflare (`wrangler login`), then:

```bash
cd backend
npm run db:migrate:remote
npm run deploy
```

Set your OpenAI API key as a secret:

```bash
wrangler secret put OPENAI_API_KEY
```

After deploying, note the Workers URL (e.g., `https://meetingnotes-api.<your-subdomain>.workers.dev`) and update `Config.swift` in the iOS app to point at it.

### iOS App

Build and archive from Xcode for distribution via TestFlight or the App Store.
