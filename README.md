# YNT Subtitle Studio

A Flutter Android app for turning long audio recordings into English SRT subtitles.

## Product requirements

- Import long audio files (target: 2 hours and longer, subject to provider upload/duration limits).
- Automatically detect the spoken source language.
- Transcribe the original speech, then translate it into English.
- Generate timestamped SRT subtitles.
- Do not add speaker labels such as "Speaker 1" or "Speaker 2".
- Process audio in bounded chunks with overlap, preserve absolute timestamps, checkpoint progress, and resume interrupted jobs.
- Provide an editable subtitle review screen with audio playback and timestamp correction.
- Export standard UTF-8 .srt files.
- Allow users to configure their own supported AI provider/API endpoint and model. Store credentials using Android secure storage; never commit API keys.

## Accuracy approach

Speech recognition and timestamp alignment are separate stages. The app must not claim perfect accuracy: uncertain or low-confidence segments should be flagged for human review. Chunk boundaries must be reconciled to avoid missing or duplicated words. Translation must preserve segment timing and meaning.

## Build

The GitHub Actions workflow creates the Android platform scaffold with Flutter, resolves dependencies, and builds a release APK. A successful workflow run is required before describing the APK as build-verified.

## Current status

Initial Flutter application scaffold. Audio transcription, alignment, translation providers, persistence, and export are planned implementation stages.
