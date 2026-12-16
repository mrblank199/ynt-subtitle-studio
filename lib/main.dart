import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

void main() => runApp(const YntApp());

class YntApp extends StatelessWidget {
  const YntApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'YNT Subtitle Studio',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFF090B10),
      colorScheme: const ColorScheme.dark(primary: Color(0xFF9B8CFF), surface: Color(0xFF171B25)),
    ),
    home: const StudioPage(),
  );
}

class Cue {
  Cue(this.start, this.end, this.text);
  double start, end;
  String text;
}

class Part {
  Part(this.file, this.offset, this.coreStart, this.coreEnd, this.temporary);
  final File file;
  final double offset;
  final double coreStart;
  final double coreEnd;
  final bool temporary;
}

class StudioPage extends StatefulWidget {
  const StudioPage({super.key});
  @override
  State<StudioPage> createState() => _StudioPageState();
}

class _StudioPageState extends State<StudioPage> {
  static const storage = FlutterSecureStorage();
  final player = AudioPlayer();
  final cues = <Cue>[];
  PlatformFile? audio;
  String base = 'https://api.openai.com/v1', model = 'whisper-1', apiKey = '';
  String alignmentUrl = '';
  String status = 'အသံဖိုင်တစ်ခုရွေးပြီး စတင်နိုင်ပါပြီ။';
  String? language;
  bool busy = false;
  double progress = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    base = await storage.read(key: 'speech_api_base') ?? base;
    model = await storage.read(key: 'speech_model') ?? model;
    apiKey = await storage.read(key: 'speech_api_key') ?? '';
    alignmentUrl = await storage.read(key: 'alignment_url') ?? '';
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  void note(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> pickAudio() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['wav', 'mp3', 'm4a', 'aac', 'flac', 'ogg', 'opus'],
    );
    if (result == null || result.files.isEmpty) return;
    final selected = result.files.single;
    if (selected.path == null) return note('ဖိုင်လမ်းကြောင်းကို ဖတ်မရပါ။');
    try {
      await player.setFilePath(selected.path!);
      if (!mounted) return;
      setState(() {
        audio = selected;
        cues.clear();
        language = null;
        progress = 0;
        status = 'အသံဖိုင်အဆင်သင့်ဖြစ်ပါပြီ။';
      });
    } catch (e) {
      note('အသံဖိုင်ဖွင့်မရပါ: ' + e.toString());
    }
  }

  Future<void> settings() async {
    final b = TextEditingController(text: base);
    final m = TextEditingController(text: model);
    final k = TextEditingController(text: apiKey);
    final a = TextEditingController(text: alignmentUrl);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF171B25),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 22, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Speech API Settings', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('OpenAI-compatible /audio/transcriptions endpoint ကို အသုံးပြုပါ။', style: TextStyle(color: Color(0xFFADB5C5))),
            const SizedBox(height: 16),
            TextField(controller: b, decoration: const InputDecoration(labelText: 'API Base URL')),
            const SizedBox(height: 12),
            TextField(controller: m, decoration: const InputDecoration(labelText: 'Speech model')),
            const SizedBox(height: 12),
            TextField(controller: k, obscureText: true, decoration: const InputDecoration(labelText: 'API Key')),
            const SizedBox(height: 12),
            TextField(controller: a, decoration: const InputDecoration(labelText: 'Forced-alignment endpoint (optional)', hintText: 'https://your-service.example/audio/alignments')),
            const SizedBox(height: 6),
            const Text('Endpoint သည် multipart file + text ကိုလက်ခံပြီး JSON segments/words start,end,text ပြန်ပေးရပါမည်။', style: TextStyle(color: Color(0xFF929BAD), fontSize: 11)),
            const SizedBox(height: 18),
            SizedBox(width: double.infinity, child: FilledButton(
              onPressed: () async {
                final clean = b.text.trim().replaceFirst(RegExp(r'/+$'), '');
                await storage.write(key: 'speech_api_base', value: clean);
                await storage.write(key: 'speech_model', value: m.text.trim());
                await storage.write(key: 'speech_api_key', value: k.text.trim());
                await storage.write(key: 'alignment_url', value: a.text.trim());
                if (!mounted) return;
                setState(() { base = clean; model = m.text.trim(); apiKey = k.text.trim(); alignmentUrl = a.text.trim(); });
                if (ctx.mounted) Navigator.pop(ctx);
                note('API settings သိမ်းပြီးပါပြီ။');
              },
              child: const Text('Save settings'),
            )),
          ],
        )),
      ),
    );
    b.dispose(); m.dispose(); k.dispose(); a.dispose();
  }

  Future<void> transcribe() async {
    if (audio?.path == null) return;
    if (apiKey.isEmpty) { await settings(); if (apiKey.isEmpty) return; }
    setState(() { busy = true; progress = 0; cues.clear(); status = 'အသံဖိုင်ကို စစ်ဆေးနေပါသည်…'; });
    final temporary = <File>[];
    try {
      final source = File(audio!.path!);
      final size = await source.length();
      List<Part> parts;
      if (audio!.name.toLowerCase().endsWith('.wav')) {
        parts = await splitPcmWave(source);
        temporary.addAll(parts.where((p) => p.temporary).map((p) => p.file));
      } else {
        if (size > 24 * 1024 * 1024) throw Exception('MP3/M4A ဖိုင်ကြီးများကို လက်ရှိ version တွင် chunk မခွဲနိုင်သေးပါ။ 24 MB အောက်ဖိုင်ကို အသုံးပြုပါ။');
        final d = player.duration?.inMilliseconds.toDouble() ?? 0;
        parts = [Part(source, 0, 0, d / 1000, false)];
      }
      for (var i = 0; i < parts.length; i++) {
        if (!mounted) return;
        final part = parts[i];
        setState(() { status = 'အသံစာသားပြောင်းနေသည် — ${i + 1}/${parts.length}'; progress = i / parts.length; });
        final request = http.MultipartRequest('POST', Uri.parse(base + '/audio/transcriptions'))
          ..headers['Authorization'] = 'Bearer ' + apiKey
          ..fields['model'] = model
          ..fields['response_format'] = 'verbose_json'
          ..fields['timestamp_granularities[]'] = 'segment'
          ..files.add(await http.MultipartFile.fromPath('file', part.file.path));
        final streamed = await request.send().timeout(const Duration(minutes: 15));
        final response = await http.Response.fromStream(streamed);
        final body = jsonDecode(response.body);
        if (response.statusCode < 200 || response.statusCode >= 300) {
          final message = body is Map ? (body['error']?['message'] ?? body['message'] ?? response.body).toString() : response.body;
          throw Exception('Transcription API ${response.statusCode}: ' + message);
        }
        if (body is! Map<String, dynamic>) throw Exception('verbose_json response မမှန်ပါ။');
        language ??= body['language']?.toString();
        final raw = <Cue>[];
        final segments = body['segments'];
        if (segments is List) {
          for (final segment in segments) {
            if (segment is! Map) continue;
            final t = (segment['text'] ?? '').toString().trim();
            final st = _number(segment['start']), en = _number(segment['end']);
            if (t.isNotEmpty && en > st) raw.add(Cue(st, en, t));
          }
        }
        final owned = raw.where((c) {
          final midpoint = (c.start + c.end) / 2 + part.offset;
          return midpoint >= part.coreStart && (midpoint < part.coreEnd || i == parts.length - 1 && midpoint <= part.coreEnd);
        }).toList();
        if (alignmentUrl.isNotEmpty && raw.isNotEmpty) {
          setState(() { status = 'Forced alignment လုပ်နေသည် — ${i + 1}/${parts.length}'; });
          final alignRequest = http.MultipartRequest('POST', Uri.parse(alignmentUrl))
            ..headers['Authorization'] = 'Bearer ' + apiKey
            ..fields['text'] = raw.map((c) => c.text).join(' ')
            ..fields['language'] = language ?? ''
            ..files.add(await http.MultipartFile.fromPath('file', part.file.path));
          final alignStream = await alignRequest.send().timeout(const Duration(minutes: 15));
          final alignResponse = await http.Response.fromStream(alignStream);
          var alignmentUsed = false;
          if (alignResponse.statusCode >= 200 && alignResponse.statusCode < 300) {
            final alignedBody = jsonDecode(alignResponse.body);
            final alignedList = alignedBody is Map ? (alignedBody['words'] ?? alignedBody['word_segments'] ?? alignedBody['segments']) : null;
            if (alignedList is List) {
              final aligned = <Cue>[];
              for (final item in alignedList) {
                if (item is! Map) continue;
                final t = (item['text'] ?? item['word'] ?? '').toString().trim();
                final st = _number(item['start']), en = _number(item['end']);
                final midpoint = (st + en) / 2 + part.offset;
                if (t.isNotEmpty && en > st && midpoint >= part.coreStart && (midpoint < part.coreEnd || i == parts.length - 1 && midpoint <= part.coreEnd)) {
                  aligned.add(Cue(st + part.offset, en + part.offset, t));
                }
              }
              if (aligned.isNotEmpty) { cues.addAll(aligned); alignmentUsed = true; }
            }
          }
          if (!alignmentUsed) {
            cues.addAll(owned.map((c) => Cue(c.start + part.offset, c.end + part.offset, c.text)));
            if (mounted) setState(() => status = 'Alignment မရပါ။ မူလ timestamps ကို ဆက်သုံးနေသည်။');
          }
        } else {
          cues.addAll(owned.map((c) => Cue(c.start + part.offset, c.end + part.offset, c.text)));
        }
        if (mounted) setState(() => progress = (i + 1) / parts.length);
      }
      cues.sort((a, b) => a.start.compareTo(b.start));
      if (cues.isEmpty) throw Exception('Timestamp segments မရရှိပါ။ API က verbose_json ကို support လုပ်ရပါမယ်။');
      if (mounted) setState(() => status = 'ပြီးပါပြီ — ${cues.length} subtitle segments');
      note('ပြီးပါပြီ။ Subtitle စာသားနဲ့ Timing ကို စစ်ဆေးပါ။');
    } catch (e) {
      if (mounted) setState(() => status = 'မအောင်မြင်ပါ — ' + e.toString());
      note('Transcription မအောင်မြင်ပါ။');
    } finally {
      for (final f in temporary) { try { await f.delete(); } catch (_) {} }
      if (mounted) setState(() => busy = false);
    }
  }

  double _number(dynamic value) => value is num ? value.toDouble() : double.tryParse(value.toString()) ?? 0;

  Future<List<Part>> splitPcmWave(File source) async {
    final raf = await source.open();
    try {
      final header = await raf.read(1024 * 1024);
      if (header.length < 44 || ascii.decode(header.sublist(0, 4), allowInvalid: true) != 'RIFF' || ascii.decode(header.sublist(8, 12), allowInvalid: true) != 'WAVE') throw Exception('မှန်ကန်သော WAV ဖိုင်မဟုတ်ပါ။');
      final data = ByteData.sublistView(Uint8List.fromList(header));
      var cursor = 12, dataHeader = -1, dataStart = -1, dataLength = 0, byteRate = 0, format = 0, bits = 0, blockAlign = 0;
      while (cursor + 8 <= header.length) {
        final id = ascii.decode(header.sublist(cursor, cursor + 4), allowInvalid: true);
        final chunkSize = data.getUint32(cursor + 4, Endian.little);
        if (id == 'fmt ' && chunkSize >= 16 && cursor + 24 <= header.length) {
          format = data.getUint16(cursor + 8, Endian.little);
          byteRate = data.getUint32(cursor + 16, Endian.little);
          blockAlign = data.getUint16(cursor + 20, Endian.little);
          bits = data.getUint16(cursor + 22, Endian.little);
        }
        if (id == 'data') { dataHeader = cursor; dataStart = cursor + 8; dataLength = chunkSize; break; }
        cursor += 8 + chunkSize + (chunkSize.isOdd ? 1 : 0);
      }
      if (format != 1 || bits != 16 || byteRate <= 0 || blockAlign <= 0 || dataStart < 0) throw Exception('Chunking အတွက် PCM 16-bit WAV လိုအပ်ပါသည်။');
      dataLength = math.min(dataLength, (await source.length()) - dataStart).toInt();
      final prefix = Uint8List.fromList(header.sublist(0, dataStart));
      final temp = await getTemporaryDirectory();
      final int maxChunkBytes = math.min(byteRate * 8 * 60, 18 * 1024 * 1024).toInt();
      final int chunkBytes = maxChunkBytes - (maxChunkBytes % blockAlign);
      final int overlapBytes = (byteRate * 8) - ((byteRate * 8) % blockAlign);
      final int stepBytes = chunkBytes - (2 * overlapBytes);
      if (stepBytes <= 0) throw Exception('Audio sample rate အလွန်မြင့်နေပါသည်။');
      final result = <Part>[];
      var coreStartByte = 0;
      while (coreStartByte < dataLength) {
        final int readStartByte = coreStartByte > overlapBytes ? coreStartByte - overlapBytes : 0;
        final int coreEndByte = math.min(dataLength, coreStartByte + stepBytes).toInt();
        final int readEndByte = math.min(dataLength, coreEndByte + overlapBytes).toInt();
        final int readLength = readEndByte - readStartByte;
        await raf.setPosition(dataStart + readStartByte);
        final audioData = await raf.read(readLength - (readLength % blockAlign));
        final outHeader = Uint8List.fromList(prefix);
        final out = ByteData.sublistView(outHeader);
        out.setUint32(4, outHeader.length - 8 + audioData.length, Endian.little);
        out.setUint32(dataHeader + 4, audioData.length, Endian.little);
        final file = File(temp.path + '/ynt_chunk_' + DateTime.now().microsecondsSinceEpoch.toString() + '_' + result.length.toString() + '.wav');
        final sink = await file.open(mode: FileMode.write);
        await sink.writeFrom(outHeader); await sink.writeFrom(audioData); await sink.close();
        result.add(Part(file, readStartByte / byteRate, coreStartByte / byteRate, coreEndByte / byteRate, true));
        coreStartByte = coreEndByte;
      }
      if (result.isEmpty) throw Exception('WAV data မတွေ့ပါ။');
      return result;
    } finally {
      await raf.close();
    }
  }

  String time(double seconds) {
    final ms = (seconds * 1000).round();
    final h = ms ~/ 3600000, m = (ms ~/ 60000) % 60, s = (ms ~/ 1000) % 60, milli = ms % 1000;
    String two(int n) => n.toString().padLeft(2, '0');
    return two(h) + ':' + two(m) + ':' + two(s) + ',' + milli.toString().padLeft(3, '0');
  }

  Future<void> exportSrt() async {
    final out = StringBuffer();
    for (var i = 0; i < cues.length; i++) {
      out.writeln((i + 1).toString());
      out.writeln(time(cues[i].start) + ' --> ' + time(cues[i].end));
      out.writeln(cues[i].text);
      out.writeln();
    }
    final bytes = Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(out.toString())]);
    final path = await FilePicker.platform.saveFile(
      dialogTitle: 'Save SRT',
      fileName: 'ynt_subtitles.srt',
      type: FileType.custom,
      allowedExtensions: ['srt'],
      bytes: bytes,
    );
    if (path != null) note('SRT ဖိုင် သိမ်းပြီးပါပြီ။');
  }

  Future<void> editCue(int index) async {
    final cue = cues[index];
    final text = TextEditingController(text: cue.text);
    final start = TextEditingController(text: cue.start.toStringAsFixed(2));
    final end = TextEditingController(text: cue.end.toStringAsFixed(2));
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: Text('Subtitle ' + (index + 1).toString()),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: text, maxLines: 4, decoration: const InputDecoration(labelText: 'စာသား')),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: TextField(controller: start, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Start seconds'))),
          const SizedBox(width: 8),
          Expanded(child: TextField(controller: end, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'End seconds'))),
        ]),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () {
          final s = double.tryParse(start.text), e = double.tryParse(end.text);
          if (s == null || e == null || e <= s || text.text.trim().isEmpty) return;
          setState(() { cue.start = s; cue.end = e; cue.text = text.text.trim(); cues.sort((a, b) => a.start.compareTo(b.start)); });
          Navigator.pop(ctx);
        }, child: const Text('Save')),
      ],
    ));
    text.dispose(); start.dispose(); end.dispose();
  }

  String duration(Duration? d) {
    if (d == null) return '--:--';
    String two(int n) => n.toString().padLeft(2, '0');
    return d.inHours > 0 ? two(d.inHours) + ':' + two(d.inMinutes.remainder(60)) + ':' + two(d.inSeconds.remainder(60))
      : two(d.inMinutes) + ':' + two(d.inSeconds.remainder(60));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('YNT SUBTITLE STUDIO', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1)),
        Text('Audio transcription workspace', style: TextStyle(fontSize: 11, color: Color(0xFF929BAD))),
      ]),
      actions: [IconButton(onPressed: busy ? null : settings, icon: const Icon(Icons.tune_rounded))],
    ),
    body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(18, 10, 18, 28), children: [
      Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(colors: [Color(0xFF30295C), Color(0xFF171D2B)]),
          border: Border.all(color: const Color(0xFF494078)),
        ),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.graphic_eq_rounded, color: Color(0xFFC3BAFF), size: 34),
          SizedBox(height: 15),
          Text('Turn long audio into SRT', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          SizedBox(height: 8),
          Text('မူရင်းဘာသာစကားအတိုင်း AI နဲ့ စာသားပြောင်းပြီး Timing ပါတဲ့ SRT ထုတ်ပါ။ Speaker 1 / Speaker 2 အမည်များ မထည့်ပါ။', style: TextStyle(color: Color(0xFFD0CDE4), height: 1.5)),
        ]),
      ),
      const SizedBox(height: 16),
      Row(children: [
        _feature(Icons.language, 'Auto language'),
        const SizedBox(width: 8),
        _feature(Icons.schedule, 'Timestamps'),
        const SizedBox(width: 8),
        _feature(Icons.segment, 'Overlap chunks'),
      ]),
      const SizedBox(height: 18),
      OutlinedButton.icon(
        onPressed: busy ? null : pickAudio,
        icon: const Icon(Icons.audio_file_rounded),
        label: const Text('အသံဖိုင်ရွေးရန်'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54), foregroundColor: const Color(0xFFC6BEFF)),
      ),
      if (audio != null) ...[
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.all(15), child: Column(children: [
          Row(children: [const Icon(Icons.audiotrack, color: Color(0xFFB7AEFF)), const SizedBox(width: 9), Expanded(child: Text(audio!.name, maxLines: 2, overflow: TextOverflow.ellipsis))]),
          StreamBuilder<Duration?>(stream: player.durationStream, builder: (ctx, s) => Align(alignment: Alignment.centerLeft, child: Text('Duration: ' + duration(s.data), style: const TextStyle(color: Color(0xFFADB5C5))))),
          StreamBuilder<Duration>(stream: player.positionStream, builder: (ctx, s) {
            final d = player.duration ?? Duration.zero, p = s.data ?? Duration.zero, max = d.inMilliseconds.toDouble();
            return Column(children: [
              Slider(value: max <= 0 ? 0 : p.inMilliseconds.clamp(0, d.inMilliseconds).toDouble(), max: max <= 0 ? 1 : max, onChanged: max <= 0 ? null : (v) => player.seek(Duration(milliseconds: v.round()))),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(duration(p), style: const TextStyle(color: Color(0xFF929BAD))),
                IconButton.filledTonal(onPressed: () => player.playing ? player.pause() : player.play(), icon: StreamBuilder<bool>(stream: player.playingStream, builder: (ctx, s) => Icon(s.data == true ? Icons.pause : Icons.play_arrow))),
                Text(duration(d), style: const TextStyle(color: Color(0xFF929BAD))),
              ]),
            ]);
          }),
        ]))),
      ],
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: busy || audio == null ? null : transcribe,
        icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.auto_awesome),
        label: Text(busy ? 'AI လုပ်ဆောင်နေပါသည်…' : 'AI နဲ့ စာသားပြောင်းရန်'),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56), backgroundColor: const Color(0xFF8978F4)),
      ),
      if (busy || progress > 0) ...[const SizedBox(height: 14), LinearProgressIndicator(value: progress, minHeight: 6)],
      const SizedBox(height: 10),
      Text(status, style: const TextStyle(color: Color(0xFF9EA7B8), fontSize: 12)),
      if (language != null) Text('Detected language: ' + language!, style: const TextStyle(color: Color(0xFF69D7C5))),
      if (cues.isNotEmpty) ...[
        const SizedBox(height: 22),
        Row(children: [
          Expanded(child: Text('SUBTITLES • ' + cues.length.toString(), style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
          FilledButton.tonalIcon(onPressed: exportSrt, icon: const Icon(Icons.file_download_outlined), label: const Text('Export SRT')),
        ]),
        const SizedBox(height: 8),
        ...List.generate(cues.length, (i) => Card(child: ListTile(
          onTap: () => editCue(i),
          leading: Text((i + 1).toString().padLeft(2, '0'), style: const TextStyle(color: Color(0xFF9B8CFF), fontWeight: FontWeight.w800)),
          title: Text(cues[i].text, maxLines: 3, overflow: TextOverflow.ellipsis),
          subtitle: Text(time(cues[i].start) + ' → ' + time(cues[i].end), style: const TextStyle(fontSize: 11, color: Color(0xFF929BAD))),
          trailing: const Icon(Icons.edit_outlined, size: 18),
        ))),
      ],
      const SizedBox(height: 18),
      const Text('Chunk overlap ၈ စက္ကန့်ပါဝင်ပြီး ထပ်နေသော subtitle များကို chunk core boundary အလိုက်ဖယ်ရှားသည်။ Forced alignment သည် Settings တွင် ကိုယ်ပိုင် alignment endpoint ထည့်သွင်းထားမှ အလုပ်လုပ်မည်။ PCM 16-bit WAV ကိုသာ အလိုအလျောက် chunk ခွဲနိုင်သေးသည်။', style: TextStyle(color: Color(0xFF727D90), fontSize: 11, height: 1.5)),
    ])),
  );

  Widget _feature(IconData icon, String label) => Expanded(child: Container(
    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 9),
    decoration: BoxDecoration(color: const Color(0xFF151923), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF282E3B))),
    child: Column(children: [Icon(icon, color: const Color(0xFFB7AEFF), size: 19), const SizedBox(height: 7), Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700))]),
  ));
}
