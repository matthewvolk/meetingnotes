# TODO

## Auth
- Tokens never expire — consider adding a TTL (e.g., 90 days) with refresh
- No server-side verification of iCloud identity — upgrade to App Attest or Sign in with Apple
- Session tokens are opaque with a DB lookup per request — could move to JWTs if request volume grows
- No token revocation UI — add ability to sign out / revoke sessions

## Backend
- No rate limiting on API endpoints
- No input validation beyond basic checks (e.g., max audio file size, title length)
- Transcribe and summarize are synchronous request-response — could be moved to durable objects or queues for long recordings
- No retry logic if OpenAI calls fail mid-pipeline (transcribe succeeds but summarize fails leaves meeting in a partial state)
- Audio chunking for recordings over 15 minutes (Whisper file size limit)

## iOS
- No offline support — recordings queue locally but processing requires network
- No pull-to-refresh or background sync for meeting status updates
- Audio playback has no seek/scrub controls
- No way to delete a meeting from the app (only swipe-to-delete on the list)
- No haptic or audio feedback when recording starts/stops
