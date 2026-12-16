import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:just_audio/just_audio.dart';

void main() => runApp(const YntSubtitleStudioApp());

class YntSubtitleStudioApp extends StatelessWidget {
  const YntSubtitleStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    const accent = Color(0xFF8B7CFF);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'YNT Subtitle Studio',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B0D12),
        colorScheme: const ColorScheme.dark(primary: accent, surface: Color(0xFF151923)),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF0B0D12)),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AudioPlayer _player = AudioPlayer();
  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  String? _audioPath;
  String? _audioName;
  String _provider = 'OpenAI compatible';
  String _model = 'whisper-1';
  bool _busy = false;

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _pickAudio() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav', 'm4a', 'aac', 'flac', 'ogg', 'opus'],
    );
    if (result == null || result.files.single.path == null) return;
    final file = result.files.single;
    try {
      await _player.setFilePath(file.path!);
      if (!mounted) return;
      setState(() {
        _audioPath = file.path;
        _audioName = file.name;
      });
      _message('အသံဖိုင်ကို ထည့်ပြီးပါပြီ။');
    } catch (e) {
      _message('ဒီအသံဖိုင်ကို ဖွင့်မရပါ: $e');
    }
  }

  Future<void> _openApiSettings() async {
    final keyController = TextEditingController(
      text: await _secureStorage.read(key: 'speech_api_key') ?? '',
    );
    final endpointController = TextEditingController(
      text: await _secureStorage.read(key: 'speech_api_endpoint') ?? 'https://api.openai.com/v1',
    );
    String provider = _provider;
    String model = _model;
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF171B26),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, refresh) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('AI Provider Settings', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: provider,
                  decoration: const InputDecoration(labelText: 'Provider', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'OpenAI compatible', child: Text('OpenAI compatible')),
                    DropdownMenuItem(value: 'Custom endpoint', child: Text('Custom endpoint')),
                  ],
                  onChanged: (value) => refresh(() => provider = value ?? provider),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: endpointController,
                  decoration: const InputDecoration(labelText: 'API Base URL', hintText: 'https://api.openai.com/v1', border: OutlineInputBorder()),
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: modelControllerFor(model, (v) => refresh(() => model = v)),
                  decoration: const InputDecoration(labelText: 'Speech model', hintText: 'whisper-1', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: keyController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'API Key', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      await _secureStorage.write(key: 'speech_api_key', value: keyController.text.trim());
                      await _secureStorage.write(key: 'speech_api_endpoint', value: endpointController.text.trim());
                      await _secureStorage.write(key: 'speech_model', value: model.trim());
                      if (!mounted) return;
                      setState(() { _provider = provider; _model = model.trim(); });
                      Navigator.pop(sheetContext);
                      _message('API settings ကို ဖုန်းထဲမှာ လုံခြုံစွာ သိမ်းပြီးပါပြီ။');
                    },
                    child: const Text('Save settings'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    keyController.dispose();
    endpointController.dispose();
  }

  TextEditingController modelControllerFor(String value, ValueChanged<String> onChanged) {
    final controller = TextEditingController(text: value);
    controller.addListener(() => onChanged(controller.text));
    return controller;
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDuration(Duration? duration) {
    if (duration == null) return '--:--';
    String two(int n) => n.toString().padLeft(2, '0');
    final h = duration.inHours;
    final m = duration.inMinutes.remainder(60);
    final s = duration.inSeconds.remainder(60);
    return h > 0 ? '${two(h)}:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('YNT Subtitle Studio', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [IconButton(onPressed: _openApiSettings, icon: const Icon(Icons.tune_rounded), tooltip: 'AI settings')],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(colors: [Color(0xFF29234F), Color(0xFF171B2A)]),
                border: Border.all(color: const Color(0xFF39345F)),
              ),
              child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.graphic_eq_rounded, size: 34, color: Color(0xFFB7AEFF)),
                SizedBox(height: 16),
                Text('Audio → Accurate SRT', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
                SizedBox(height: 8),
                Text('အသံကို AI နဲ့ စာသားပြောင်း၊ Timing ချိန်ညှိပြီး SRT ထုတ်ရန်။ Speaker 1 / Speaker 2 အမည်များ မထည့်ပါ။', style: TextStyle(color: Color(0xFFB8BECC), height: 1.5)),
              ]),
            ),
            const SizedBox(height: 18),
            _InfoTile(icon: Icons.language, title: 'Auto language detection', subtitle: 'မူရင်းအသံထဲက ဘာသာစကားကို အလိုအလျောက် သိရှိရန်'),
            _InfoTile(icon: Icons.timer_outlined, title: 'Word and segment timing', subtitle: 'စာသားနဲ့ Timing ကို သီးခြားစစ်ဆေးပြီး ညှိရန်'),
            _InfoTile(icon: Icons.hourglass_bottom, title: 'Long audio workflow', subtitle: '၂ နာရီကျော်ဖိုင်များအတွက် အပိုင်းလိုက်လုပ်ဆောင်ပြီး ပြန်ဆက်နိုင်ရန်'),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _busy ? null : _pickAudio,
              icon: const Icon(Icons.audio_file_rounded),
              label: const Text('အသံဖိုင်ရွေးရန်'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
            ),
            if (_audioPath != null) ...[
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [const Icon(Icons.audiotrack, color: Color(0xFFB7AEFF)), const SizedBox(width: 10), Expanded(child: Text(_audioName ?? 'Audio file', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)))]),
                    const SizedBox(height: 12),
                    StreamBuilder<Duration?>(
                      stream: _player.durationStream,
                      builder: (context, snapshot) => Text('ကြာချိန်: ${_formatDuration(snapshot.data)}', style: const TextStyle(color: Color(0xFFB8BECC))),
                    ),
                    StreamBuilder<Duration>(
                      stream: _player.positionStream,
                      builder: (context, snapshot) {
                        final duration = _player.duration ?? Duration.zero;
                        final position = snapshot.data ?? Duration.zero;
                        final max = duration.inMilliseconds.toDouble();
                        return Column(children: [
                          Slider(
                            value: max <= 0 ? 0 : position.inMilliseconds.clamp(0, duration.inMilliseconds).toDouble(),
                            max: max <= 0 ? 1 : max,
                            onChanged: max <= 0 ? null : (v) => _player.seek(Duration(milliseconds: v.round())),
                          ),
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                            Text(_formatDuration(position), style: const TextStyle(color: Color(0xFF9EA6B6))),
                            IconButton.filledTonal(
                              onPressed: () async => _player.playing ? _player.pause() : _player.play(),
                              icon: StreamBuilder<bool>(stream: _player.playingStream, builder: (context, s) => Icon(s.data == true ? Icons.pause : Icons.play_arrow)),
                            ),
                            Text(_formatDuration(duration), style: const TextStyle(color: Color(0xFF9EA6B6))),
                          ]),
                        ]);
                      },
                    ),
                  ]),
                ),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: null,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('AI နဲ့ SRT ထုတ်ရန် — နောက်အဆင့်တွင် ဖွင့်မည်'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            ),
            const SizedBox(height: 10),
            TextButton.icon(onPressed: _openApiSettings, icon: const Icon(Icons.key), label: const Text('AI API Key / Model သတ်မှတ်ရန်')),
            const Center(child: Text('API Key ကို Android Secure Storage ထဲတွင် သိမ်းဆည်းသည်', style: TextStyle(color: Color(0xFF858D9D), fontSize: 11))),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Card(
    color: const Color(0xFF151923),
    child: ListTile(
      leading: CircleAvatar(backgroundColor: const Color(0xFF28234D), child: Icon(icon, color: const Color(0xFFB7AEFF))),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle, style: const TextStyle(color: Color(0xFF9EA6B6))),
    ),
  );
}
