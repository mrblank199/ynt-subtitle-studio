// Flutter stable 3.50 currently flags the public Material library as deprecated.
// Keep using Flutter's supported Material widgets until the replacement package
// is part of the stable Flutter SDK migration path.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

void main() {
  runApp(const YntSubtitleStudioApp());
}

class YntSubtitleStudioApp extends StatelessWidget {
  const YntSubtitleStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    const background = Color(0xFF0B0D12);
    const surface = Color(0xFF151923);
    const accent = Color(0xFF8B7CFF);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'YNT Subtitle Studio',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: background,
        colorScheme: const ColorScheme.dark(
          primary: accent,
          surface: surface,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(
          color: surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFF252B38)),
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'YNT Subtitle Studio',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  colors: [Color(0xFF28234D), Color(0xFF171B2A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(color: const Color(0xFF39345F)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.graphic_eq_rounded, size: 34, color: Color(0xFFB7AEFF)),
                  SizedBox(height: 18),
                  Text(
                    'Audio to English Subtitles',
                    style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Turn long recordings into timed English SRT subtitles. '
                    'Source language detection, transcription and translation '
                    'will run as separate reviewable steps.',
                    style: TextStyle(color: Color(0xFFB8BECC), height: 1.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const _FeatureTile(
              icon: Icons.language_rounded,
              title: 'Automatic language detection',
              subtitle: 'Detect the spoken language from the audio.',
            ),
            const _FeatureTile(
              icon: Icons.hearing_rounded,
              title: 'Transcription and timing',
              subtitle: 'Recognize speech and align subtitle timestamps.',
            ),
            const _FeatureTile(
              icon: Icons.translate_rounded,
              title: 'English-only SRT output',
              subtitle: 'Translate subtitle text while preserving timing. No speaker labels.',
            ),
            const _FeatureTile(
              icon: Icons.pause_circle_outline_rounded,
              title: 'Long-job recovery',
              subtitle: 'Chunked processing with progress checkpoints and resume support.',
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Audio import and AI processing are coming in the next build stage.'),
                  ),
                );
              },
              icon: const Icon(Icons.audio_file_rounded),
              label: const Text('Select audio file'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                backgroundColor: const Color(0xFF7566F5),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Center(
              child: Text(
                'Designed for long-form audio • English SRT',
                style: TextStyle(color: Color(0xFF858D9D), fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF28234D),
          child: Icon(icon, color: const Color(0xFFB7AEFF)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(subtitle, style: const TextStyle(color: Color(0xFF9EA6B6))),
        ),
      ),
    );
  }
}
