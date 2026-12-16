# YNT Subtitle Studio

Flutter Android app for direct GitHub import into FlutLab.

## FlutLab import

1. Sign in at https://flutlab.io.
2. Choose the option to create/import a project from a GitHub codebase.
3. Enter https://github.com/mrblank199/ynt-subtitle-studio and select main.
4. Open the imported project, run Pub Get if prompted, select an Android build target, then choose Build Project.

The repository includes an Android Gradle scaffold and does not depend on GitHub Actions to generate the Android folder.

## Implemented in this rebuild

- Dark mobile-first Flutter interface.
- Audio selection and playback preview.
- API base URL, speech model and API key stored with Flutter Secure Storage.
- OpenAI-compatible multipart /audio/transcriptions request using verbose_json segment timestamps.
- Automatic language detection (language parameter omitted).
- Sequential PCM 16-bit WAV chunk transcription (8-minute chunks) with an 8-second context margin on each side of chunk boundaries.
- Overlap reconciliation: each chunk owns a non-overlapping timeline window; segment midpoints outside that window are discarded to prevent duplicate subtitles.
- Optional forced alignment: configure a compatible alignment endpoint in Settings; aligned word/segment timestamps replace ASR segment timestamps when a valid response is returned.
- Subtitle review/editing and UTF-8 SRT export.
- No speaker labels are created.

## Known limitations — not yet production complete

- Long recordings are chunked only when they are PCM 16-bit WAV. MP3/M4A and other formats are currently limited to 24 MB and are sent as a single request.
- Forced alignment is an optional external service, not built into the OpenAI transcription endpoint. Configure an endpoint that accepts multipart `file`, `text`, and optional `language`, plus Bearer API authentication, and returns JSON with `words` or `segments` arrays containing `start`, `end`, and `text` (or `word`) fields. Returned times must be relative to the uploaded chunk.
- If alignment is not configured or fails, the app falls back to the speech-recognition timestamps. Boundary words and all timestamps still need human review.
- The configured endpoint/model must support multipart /audio/transcriptions, verbose_json, and segment timestamps. Provider limits vary.
- No FlutLab Android build or physical-device transcription has yet been verified. The overlap and alignment pipeline has been added to source but still requires a successful FlutLab build and real-audio tests. Do not treat the APK as build-tested until FlutLab reports a successful build.
