# YNT Subtitle Studio

Flutter Android app for converting long-form audio into timed SRT subtitles.

## Confirmed product behavior
- Import audio recordings and preview/play the selected file.
- Target long recordings of 2 hours or more, processed in chunks rather than one oversized request.
- Detect the spoken source language automatically.
- Transcribe speech in the original language before optional translation.
- Align words/segments to the original audio timeline.
- Do not emit speaker labels such as "Speaker 1" or "Speaker 2".
- Flag uncertain speech for manual review rather than inventing words.
- Edit subtitle text and timestamps, then export UTF-8 SRT.
- Configure an API endpoint, model, and user API key. API keys are stored in Android secure storage, never in source control.

## Accuracy design
Speech recognition and forced alignment are separate stages. Chunk boundaries need overlap and reconciliation to avoid dropped or duplicated words. Translation must preserve segment timestamps. Accuracy depends on audio clarity, language/model support, provider limits, and human review; perfect transcription cannot be guaranteed.

## Current implementation stage
The current app includes the dark Flutter shell, audio file selection and playback preview, and secure API settings. The transcription/chunking/alignment/translation/editor/SRT export pipeline is not yet implemented. The AI action is intentionally disabled until that pipeline is added and tested.

## Build verification
GitHub Actions generates the Android platform scaffold, resolves dependencies, analyzes, tests, builds a release APK, and uploads it as an artifact. A successful workflow run is required before calling the APK build-verified.
