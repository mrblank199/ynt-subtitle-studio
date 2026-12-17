# HK Subtitle Editor

Flutter Android app for watching local videos with SRT subtitles and editing subtitle timing/text.

## Import into FlutLab

1. Sign in at https://flutlab.io.
2. Create/import a Flutter project from GitHub.
3. Enter https://github.com/mrblank199/ynt-subtitle-studio and choose the main branch.
4. Run Pub Get if prompted, select Android, and build the project in FlutLab.

## Features

- Select and play a local video file.
- Open an external SRT subtitle file.
- Display the active subtitle over the video while it plays.
- Tap any subtitle row to seek the video to that subtitle's exact start time.
- Active subtitle row is highlighted during playback.
- Edit subtitle text and start/end timestamps.
- Insert a line break (BR) at the text cursor. SRT export writes a real newline, not an HTML break tag.
- Existing HTML break tags in imported subtitle text are converted to line breaks.
- Export edited subtitles as UTF-8 SRT.

## Notes

- No AI, speech recognition, hosted AI service, API token, or backend is used.
- Video playback uses the VLC native engine (LibVLC), which supports a wider range of containers and codecs than Android's default player. Actual playback still depends on the media file, device architecture, and available VLC decoders.
- VLC bundles native Android libraries, so the APK will be larger than the previous `video_player` build.
- The Android build and playback still need to be verified in FlutLab on a physical Android device.
