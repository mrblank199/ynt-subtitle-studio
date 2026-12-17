import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_vlc_player/vlc_player_flutter.dart';

void main() => runApp(const YntApp());

class YntApp extends StatelessWidget {
  const YntApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'HK SUBTITLE EDITOR',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark, useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFF090713),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0C0A18), foregroundColor: Colors.white,
        elevation: 0, centerTitle: false, surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(color: Color(0xFF171426), elevation: 0, margin: EdgeInsets.only(bottom: 9)),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF9B55FF), secondary: Color(0xFFB78AFF),
        surface: Color(0xFF171426), onSurface: Colors.white,
      ),
    ),
    home: const AppSplashScreen(),
  );
}

class AppSplashScreen extends StatefulWidget {
  const AppSplashScreen({super.key});
  @override
  State<AppSplashScreen> createState() => _AppSplashScreenState();
}

class _AppSplashScreenState extends State<AppSplashScreen> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds:180), () {
      if (mounted) setState(() => _show = true);
    });
    Future.delayed(const Duration(milliseconds:2400), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          pageBuilder: (_, animation, secondaryAnimation) => const StudioPage(),
          transitionsBuilder: (_, animation, secondaryAnimation, child) =>
            FadeTransition(opacity:animation, child:child),
          transitionDuration: const Duration(milliseconds:350),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF090B10),
    body: Stack(
      children: [
        Positioned(top:-110,right:-90,child:Container(
          width:300,height:300,
          decoration:BoxDecoration(shape:BoxShape.circle,
            gradient:RadialGradient(colors:[
              const Color(0xFF7057D8).withOpacity(0.22),
              const Color(0xFF090B10).withOpacity(0),
            ])),
        )),
        Center(
          child: AnimatedOpacity(
            opacity:_show ? 1 : 0,
            duration:const Duration(milliseconds:700),
            curve:Curves.easeOut,
            child: AnimatedScale(
              scale:_show ? 1 : 0.88,
              duration:const Duration(milliseconds:700),
              curve:Curves.easeOutBack,
              child:Column(
                mainAxisSize:MainAxisSize.min,
                children:[
                  Container(
                    width:104,height:104,
                    decoration:BoxDecoration(
                      borderRadius:BorderRadius.circular(30),
                      gradient:const LinearGradient(
                        begin:Alignment.topLeft,end:Alignment.bottomRight,
                        colors:[Color(0xFFB7A8FF),Color(0xFF6049C6),Color(0xFF30235F)],
                      ),
                      boxShadow:[
                        BoxShadow(color:const Color(0xFF8068E8).withOpacity(0.30),
                          blurRadius:36,spreadRadius:2),
                      ],
                    ),
                    child:const Center(
                      child:Text('HK',style:TextStyle(
                        color:Colors.white,fontSize:43,fontWeight:FontWeight.w900,
                        letterSpacing:-2,
                        shadows:[Shadow(color:Color(0x66000000),blurRadius:8,offset:Offset(0,3))],
                      )),
                    ),
                  ),
                  const SizedBox(height:25),
                  const Text('HK SUBTITLE EDITOR',style:TextStyle(
                    color:Colors.white,fontSize:19,fontWeight:FontWeight.w900,
                    letterSpacing:1.3,
                  )),
                  const SizedBox(height:8),
                  const Text('VIDEO  •  SUBTITLE  •  EDIT',style:TextStyle(
                    color:Color(0xFF9EA7B8),fontSize:10,fontWeight:FontWeight.w700,
                    letterSpacing:2.1,
                  )),
                  const SizedBox(height:38),
                  SizedBox(width:94,child:ClipRRect(
                    borderRadius:BorderRadius.circular(10),
                    child:const LinearProgressIndicator(
                      minHeight:3,
                      backgroundColor:Color(0xFF252A38),
                      color:Color(0xFF9B8CFF),
                    ),
                  )),
                ],
              ),
            ),
          ),
        ),
        const Positioned(
          left:0,right:0,bottom:34,
          child:Text('Developer by kyal yaung min lay',
            textAlign:TextAlign.center,
            style:TextStyle(color:Color(0xFF737D91),fontSize:10,letterSpacing:0.5)),
        ),
      ],
    ),
  );
}

class Cue {
  Cue(this.start, this.end, this.text);
  double start, end;
  String text;
  bool edited = false;
}

class WatchEntry {
  WatchEntry({required this.name, required this.path, this.position = 0,
    this.duration = 0, this.completed = false, this.updatedAt = 0});
  final String name, path;
  double position, duration;
  bool completed;
  int updatedAt;
  Map<String, dynamic> toJson() => {'name':name,'path':path,'position':position,
    'duration':duration,'completed':completed,'updatedAt':updatedAt};
  factory WatchEntry.fromJson(Map<String,dynamic> j) => WatchEntry(
    name: j['name'] as String, path: j['path'] as String,
    position: (j['position'] as num? ?? 0).toDouble(),
    duration: (j['duration'] as num? ?? 0).toDouble(),
    completed: j['completed'] as bool? ?? false,
    updatedAt: j['updatedAt'] as int? ?? 0);
}

class StudioPage extends StatefulWidget {
  const StudioPage({super.key});
  @override
  State<StudioPage> createState() => _StudioPageState();
}

class _StudioPageState extends State<StudioPage> {
  VlcPlayerController? _player;
  PlatformFile? _videoFile, _srtFile;
  final List<Cue> _cues = [];
  int _active = -1;
  bool _showAll = true;
  String _status = 'Video နဲ့ SRT ဖိုင်ကို ရွေးပြီး စတင်အသုံးပြုနိုင်ပါပြီ။';
  final List<WatchEntry> _watchHistory = [];
  String? _currentVideoPath;
  int _lastProgressSave = 0;
  static const String _historyKey = 'hk_subtitle_watch_history_v1';
  VlcPlayerValue? get _value => _player?.value;
  int _selectedTab = 0;
  final Set<int> _selectedCues = {};
  final List<List<Map<String,dynamic>>> _undoStack = [];
  final List<List<Map<String,dynamic>>> _redoStack = [];
  double _previewFontSize = 16;
  Color _previewColor = Colors.white;
  static const String _projectKey = 'hk_subtitle_autosave_v1';
  bool _selectMode = false;

  List<Map<String,dynamic>> _snapshot() => _cues.map((x)=>{'start':x.start,'end':x.end,'text':x.text,'edited':x.edited}).toList();
  void _rememberUndo() {
    _undoStack.add(_snapshot());
    if(_undoStack.length>40)_undoStack.removeAt(0);
    _redoStack.clear();
  }
  Future<void> _autoSaveProject() async {
    if(_cues.isEmpty)return;
    final p=await SharedPreferences.getInstance();
    await p.setString(_projectKey,jsonEncode(_snapshot()));
  }
  Future<void> _restoreAutoSave() async {
    try {
      final p=await SharedPreferences.getInstance();
      final raw=p.getString(_projectKey);
      if(raw==null||_cues.isNotEmpty)return;
      final rows=(jsonDecode(raw) as List).whereType<Map>();
      final restored=rows.map((m){
        final x=Cue((m['start'] as num).toDouble(),(m['end'] as num).toDouble(),m['text'] as String);
        x.edited=m['edited'] as bool? ?? false;return x;
      }).toList();
      if(restored.isNotEmpty&&mounted)setState(()=>_cues..clear()..addAll(restored));
    } catch (_) {}
  }
  List<Cue> _fromSnapshot(List<Map<String,dynamic>> rows)=>rows.map((m){
    final x=Cue((m['start'] as num).toDouble(),(m['end'] as num).toDouble(),m['text'] as String);
    x.edited=m['edited'] as bool? ?? false;return x;
  }).toList();
  Future<void> _undo() async {
    if(_undoStack.isEmpty){_msg('Undo လုပ်ရန် မရှိသေးပါ။');return;}
    _redoStack.add(_snapshot());final old=_undoStack.removeLast();
    setState((){_cues..clear()..addAll(_fromSnapshot(old));_active=-1;});
    await _autoSaveProject();
  }
  Future<void> _redo() async {
    if(_redoStack.isEmpty){_msg('Redo လုပ်ရန် မရှိသေးပါ။');return;}
    _undoStack.add(_snapshot());final next=_redoStack.removeLast();
    setState((){_cues..clear()..addAll(_fromSnapshot(next));_active=-1;});
    await _autoSaveProject();
  }
  Future<void> _findReplace() async {
    final a=TextEditingController(),b=TextEditingController();
    await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      title:const Text('Find & Replace'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        TextField(controller:a,decoration:const InputDecoration(labelText:'ရှာမည့်စာသား')),
        TextField(controller:b,decoration:const InputDecoration(labelText:'အစားထိုးမည့်စာသား')),
      ]),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('ပိတ်မည်')),
        FilledButton(onPressed:(){
          if(a.text.isEmpty)return;
          final hits=_cues.where((x)=>x.text.contains(a.text)).length;
          if(hits==0){_msg('မတွေ့ပါ။');return;}
          _rememberUndo();
          setState(()=>_cues.where((x)=>x.text.contains(a.text)).forEach((x){x.text=x.text.replaceAll(a.text,b.text);x.edited=true;}));
          _autoSaveProject();Navigator.pop(ctx);_msg(hits.toString()+' ကြောင်း အစားထိုးပြီးပါပြီ။');
        },child:const Text('Replace All')),
      ],
    ));
    a.dispose();b.dispose();
  }
  Future<void> _adjustSync() async {
    double offset=0;
    await showDialog<void>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,local)=>AlertDialog(
      title:const Text('Sync Adjustment'),
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        Text((offset>=0?'+':'')+offset.toStringAsFixed(1)+' sec'),
        Slider(min:-10,max:10,divisions:200,value:offset,onChanged:(v)=>local(()=>offset=v)),
        const Text('အပေါင်း = နောက်ကျ၊ အနုတ် = စော',style:TextStyle(fontSize:11)),
      ]),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('မလုပ်တော့ပါ')),
        FilledButton(onPressed:(){
          _rememberUndo();
          setState(()=>_cues.forEach((x){x.start=(x.start+offset).clamp(0,double.infinity).toDouble();x.end=(x.end+offset).clamp(0,double.infinity).toDouble();x.edited=true;}));
          _autoSaveProject();Navigator.pop(ctx);
        },child:const Text('အသုံးပြုမည်')),
      ],
    )));
  }
  void _toggleSelection(int i)=>setState(()=>_selectedCues.contains(i)?_selectedCues.remove(i):_selectedCues.add(i));
  Future<void> _multiEdit() async {
    if(_selectedCues.isEmpty){_msg('Subtitle များကို အရင်ရွေးပါ။');return;}
    final prefix=TextEditingController();
    await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(_selectedCues.length.toString()+' ကြောင်းကို တစ်ပြိုင်နက်ပြင်ရန်'),
      content:TextField(controller:prefix,decoration:const InputDecoration(labelText:'စာသားအစတွင် ထည့်ရန်')),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('ပိတ်မည်')),
        FilledButton(onPressed:(){
          _rememberUndo();
          setState(()=>_selectedCues.forEach((i){_cues[i].text=prefix.text+_cues[i].text;_cues[i].edited=true;}));
          _selectedCues.clear();_autoSaveProject();Navigator.pop(ctx);
        },child:const Text('အသုံးပြုမည်')),
      ],
    ));
    prefix.dispose();
  }
  String _assStamp(double value) {
    final cs=(value*100).round(),h=cs~/360000,m=(cs~/6000)%60,s=(cs~/100)%60,cc=cs%100;
    String two(int n)=>n.toString().padLeft(2,'0');
    return h.toString()+':'+two(m)+':'+two(s)+'.'+two(cc);
  }
  Future<void> _exportAs(String format) async {
    if(_cues.isEmpty)return;
    final out=StringBuffer();
    if(format=='ass'){
      out.write('[Script Info]\nScriptType: v4.00+\n\n[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding\nStyle: Default,Arial,48,&H00FFFFFF,&H000000FF,&H00000000,&H80000000,0,0,1,2,1,2,20,20,30,1\n\n[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n');
      for(final x in _cues)out.writeln('Dialogue: 0,'+_assStamp(x.start)+','+_assStamp(x.end)+',Default,,0,0,0,,'+x.text.replaceAll('\n',r'\N'));
    } else {
      if(format=='vtt')out.write('WEBVTT\n\n');
      for(var i=0;i<_cues.length;i++){
        final x=_cues[i];
        if(format=='srt')out.writeln((i+1).toString());
        final sep=format=='vtt'?'.':',';
        out.writeln(_stamp(x.start).replaceAll(',',sep)+' --> '+_stamp(x.end).replaceAll(',',sep));
        out.writeln(x.text);out.writeln();
      }
    }
    final ext=format;
    final bytes=Uint8List.fromList([0xEF,0xBB,0xBF,...utf8.encode(out.toString())]);
    final path=await FilePicker.platform.saveFile(dialogTitle:format.toUpperCase()+' သိမ်းရန်',
      fileName:'hk_subtitles.'+ext,type:FileType.custom,allowedExtensions:[ext],bytes:bytes);
    if(path!=null)_msg(format.toUpperCase()+' ဖိုင် သိမ်းပြီးပါပြီ။');
  }
  Widget _timelinePage() => _cues.isEmpty?const Center(child:Text('SRT ဖိုင်ကို အရင်ဖွင့်ပါ။')):
    ListView.builder(padding:const EdgeInsets.all(12),itemCount:_cues.length,itemBuilder:(ctx,i){
      final x=_cues[i];return Card(child:ListTile(
        leading:Text(_clock(Duration(milliseconds:(x.start*1000).round()))),
        title:Text(x.text,maxLines:2,overflow:TextOverflow.ellipsis),
        subtitle:Padding(padding:const EdgeInsets.only(top:7),child:LinearProgressIndicator(
          value:(_value?.duration.inMilliseconds??0)>0?(x.start*1000/_value!.duration.inMilliseconds).clamp(0.0,1.0):0)),
        onTap:()=>_seek(i),trailing:IconButton(onPressed:()=>_edit(i),icon:const Icon(Icons.edit)),
      ));
    });
  Widget _stylePage()=>ListView(padding:const EdgeInsets.all(18),children:[
    const Text('SUBTITLE STYLE PREVIEW',style:TextStyle(fontWeight:FontWeight.w900,color:Color(0xFFBFA9FF))),
    const SizedBox(height:16),
    Container(height:150,alignment:Alignment.center,padding:const EdgeInsets.all(16),
      decoration:BoxDecoration(color:Colors.black,borderRadius:BorderRadius.circular(16),border:Border.all(color:const Color(0xFF6334B8))),
      child:Text(_active>=0?_cues[_active].text:'Anime subtitle preview',textAlign:TextAlign.center,
        style:TextStyle(fontSize:_previewFontSize,color:_previewColor,fontWeight:FontWeight.w800))),
    const SizedBox(height:16),Text('Font Size '+_previewFontSize.round().toString()),
    Slider(min:12,max:36,value:_previewFontSize,onChanged:(v)=>setState(()=>_previewFontSize=v)),
    const Text('Text Color'),
    Wrap(spacing:12,children:[for(final color in [Colors.white,Colors.yellow,Colors.cyan,Colors.pink,Colors.lightGreen])
      GestureDetector(onTap:()=>setState(()=>_previewColor=color),child:CircleAvatar(radius:15,backgroundColor:color,
        child:_previewColor==color?const Icon(Icons.check,color:Colors.black,size:16):null))]),
  ]);
  Widget _toolsPage()=>ListView(padding:const EdgeInsets.all(14),children:[
    Card(child:ListTile(leading:const Icon(Icons.search),title:const Text('Find & Replace'),onTap:_findReplace)),
    Card(child:ListTile(leading:const Icon(Icons.sync),title:const Text('Sync Adjustment'),onTap:_adjustSync)),
    Card(child:ListTile(leading:const Icon(Icons.checklist),title:const Text('Multi-Select Editing'),
      subtitle:Text(_selectedCues.length.toString()+' ခု ရွေးထားသည်'),onTap:_multiEdit)),
    Card(child:ListTile(leading:const Icon(Icons.undo),title:const Text('Undo / Redo'),
      trailing:Row(mainAxisSize:MainAxisSize.min,children:[
        IconButton(onPressed:_undo,icon:const Icon(Icons.undo)),IconButton(onPressed:_redo,icon:const Icon(Icons.redo))]))),
    Card(child:ListTile(leading:const Icon(Icons.save),title:const Text('Auto Save Project'),
      subtitle:const Text('ပြင်ဆင်မှုများကို ဖုန်းထဲ အလိုအလျောက်သိမ်းသည်'))),
    Card(child:ListTile(leading:const Icon(Icons.file_download),title:const Text('Export SRT / ASS / VTT'),
      onTap:()=>showModalBottomSheet(context:context,builder:(ctx)=>SafeArea(child:Wrap(children:[
        for(final fmt in ['srt','ass','vtt'])ListTile(title:Text('Export '+fmt.toUpperCase()),onTap:(){Navigator.pop(ctx);_exportAs(fmt);})
      ]))))),
  ]);
  Widget _menuItem(IconData icon, String label, int index) {
    final selected = _selectedTab == index;
    return ListTile(
      leading: Icon(icon, color: selected ? const Color(0xFFBFA9FF) : const Color(0xFF929BAD)),
      title: Text(label, style: TextStyle(
        color: selected ? Colors.white : const Color(0xFFD5D0E2),
        fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
      )),
      selected: selected,
      selectedTileColor: const Color(0xFF34205C),
      onTap: () {
        setState(() => _selectedTab = index);
        Navigator.pop(context);
      },
    );
  }

  Widget _navigationPage()=>_selectedTab==1?_timelinePage():_selectedTab==2?_stylePage():_toolsPage();


  @override
  void initState() {
    super.initState();
    _loadWatchHistory();
    _restoreAutoSave();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Developer by kyal yaung min lay',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.4),
          ),
          duration: const Duration(seconds: 5),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF39266F),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          margin: const EdgeInsets.fromLTRB(24, 0, 24, 22),
        ),
      );
    });
  }

  @override
  void dispose() { _player?.dispose(); super.dispose(); }

  Future<void> _pickVideo() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.custom,
      allowedExtensions: ['mp4','m4v','mov','mkv','webm','avi']);
    if (r == null || r.files.isEmpty) return;
    final picked = r.files.single;
    if (picked.path == null) { _msg('Video ဖိုင်ကို ဖတ်မရပါ။'); return; }
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final videoDir = Directory('${appDir.path}/saved_videos');
      if (!await videoDir.exists()) await videoDir.create(recursive:true);
      final safeName = picked.name.replaceAll(RegExp(r'[^A-Za-z0-9._ -]'), '_');
      final target = File('${videoDir.path}/${DateTime.now().microsecondsSinceEpoch}_${safeName}');
      _msg('Video ကို App ထဲသို့ ကူးသိမ်းနေပါသည်…');
      final saved = await File(picked.path!).copy(target.path);
      await _openStoredVideo(saved.path, picked.name, resume:false);
    } catch (e) {
      _msg('Video ကူးသိမ်းမရပါ။ ဖုန်း Storage နေရာလွတ်ကို စစ်ဆေးပါ။');
      if (mounted) setState(() => _status = e.toString());
    }
  }

  Future<void> _openStoredVideo(String path, String name, {required bool resume}) async {
    VlcPlayerController? next;
    try {
      final file = File(path);
      if (!await file.exists()) { _msg('သိမ်းထားသော Video ဖိုင်ကို ရှာမတွေ့ပါ။'); return; }
      next = VlcPlayerController.file(file, autoPlay:false, hwAcc:HwAcc.auto);
      final old = _player;
      old?.removeListener(_videoChanged);
      next.addListener(_videoChanged);
      if (!mounted) { await next.dispose(); return; }
      final storedSize = await file.length();
      setState(() {
        _player = next;
        _videoFile = PlatformFile(name:name, path:path, size:storedSize);
        _currentVideoPath = path;
        _resumeApplied = false;
        _active = -1;
        _status = 'VLC က Video ကို ဖွင့်နေပါသည်…';
      });
      await old?.dispose();
      final entry = _watchHistory.firstWhere(
        (e) => e.path == path,
        orElse: () => WatchEntry(name:name,path:path));
      if (!_watchHistory.any((e) => e.path == path)) _watchHistory.insert(0,entry);
      entry.updatedAt = DateTime.now().millisecondsSinceEpoch;
      await _saveWatchHistory();
      if (resume && entry.position > 0) {
        // VLC duration is available after initialization; the listener performs the resume.
        _pendingResume = entry.position;
      } else {
        _pendingResume = 0;
      }
      if (mounted) setState(() {});
    } catch (e) {
      await next?.dispose();
      _msg('Video ဖွင့်မရပါ။ ဖိုင်ပျက်နေခြင်း သို့မဟုတ် မထောက်ပံ့သော Codec ဖြစ်နိုင်ပါသည်။');
      if (mounted) setState(() => _status = e.toString());
    }
  }

  double _pendingResume = 0;
  bool _resumeApplied = false;

  Future<void> _loadWatchHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_historyKey);
      if (raw == null) return;
      final list = (jsonDecode(raw) as List).whereType<Map>()
        .map((e) => WatchEntry.fromJson(Map<String,dynamic>.from(e))).toList();
      final valid = <WatchEntry>[];
      for (final e in list) {
        if (await File(e.path).exists()) valid.add(e);
      }
      if (!mounted) return;
      setState(() { _watchHistory..clear()..addAll(valid); });
      if (valid.length != list.length) await _saveWatchHistory();
    } catch (_) {}
  }

  Future<void> _saveWatchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_historyKey,
      jsonEncode(_watchHistory.map((e) => e.toJson()).toList()));
  }

  Future<void> _persistCurrentProgress() async {
    final path = _currentVideoPath, v = _value;
    if (path == null || v == null || !v.isInitialized) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastProgressSave < 3000 && v.isPlaying) return;
    _lastProgressSave = now;
    final i = _watchHistory.indexWhere((e) => e.path == path);
    if (i < 0) return;
    final entry = _watchHistory[i];
    entry.position = v.position.inMilliseconds / 1000.0;
    entry.duration = v.duration.inMilliseconds / 1000.0;
    entry.completed = entry.duration > 0 && entry.position >= entry.duration - 10;
    entry.updatedAt = now;
    await _saveWatchHistory();
    if (mounted) setState(() {});
  }

  Future<void> _resumeEntry(WatchEntry entry) async {
    await _openStoredVideo(entry.path, entry.name, resume:true);
  }

  void _videoChanged() {
    final v = _value;
    if (v == null || !mounted) return;
    if (v.hasError) {
      setState(() => _status = 'Video ဖွင့်မရပါ: ' + v.errorDescription);
      return;
    }
    if (!v.isInitialized) return;
    if (!_resumeApplied && _pendingResume > 0 && v.duration.inMilliseconds > 0) {
      _resumeApplied = true;
      final target = _pendingResume;
      _pendingResume = 0;
      if (target < v.duration.inMilliseconds / 1000.0 - 1) {
        _player?.seekTo(Duration(milliseconds:(target * 1000).round()));
      }
    }
    _persistCurrentProgress();
    final t = v.position.inMilliseconds / 1000.0;
    var found = -1;
    for (var i = 0; i < _cues.length; i++) {
      if (t >= _cues[i].start && t < _cues[i].end) { found = i; break; }
    }
    if (mounted) setState(() {
      _active = found;
      _status = 'VLC Playback • Video အဆင်သင့်ဖြစ်ပါပြီ။';
    });
  }

  Future<void> _pickSrt() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.custom,
      allowedExtensions: ['srt','txt'], withData: true);
    if (r == null || r.files.isEmpty) return;
    final f = r.files.single;
    try {
      final source = f.bytes != null
        ? utf8.decode(f.bytes!, allowMalformed: true)
        : await File(f.path!).readAsString(encoding: utf8);
      final parsed = _parse(source);
      if (parsed.isEmpty) throw Exception('SRT subtitle မတွေ့ပါ။');
      if (!mounted) return;
      setState(() {
        _srtFile = f; _cues..clear()..addAll(parsed); _active = -1;
        _status = 'SRT ဖွင့်ပြီးပါပြီ — ' + parsed.length.toString() + ' စာကြောင်း';
      });
      _autoSaveProject();
      _msg(parsed.length.toString() + ' subtitle စာကြောင်း ဖွင့်ပြီးပါပြီ။');
    } catch (e) { _msg('SRT ဖွင့်မရပါ: ' + e.toString()); }
  }

  List<Cue> _parse(String source) {
    final normalized = source.replaceFirst('\uFEFF','').replaceAll('\r\n','\n').replaceAll('\r','\n');
    final blocks = normalized.split(RegExp(r'\n\s*\n'));
    final pattern = RegExp(r'(\d{1,}):(\d{2}):(\d{2})[,.](\d{1,3})\s*-->\s*(\d{1,}):(\d{2}):(\d{2})[,.](\d{1,3})');
    final result = <Cue>[];
    for (final block in blocks) {
      final lines = block.split('\n');
      Match? match; var lineIndex = -1;
      for (var i = 0; i < lines.length; i++) {
        final candidate = pattern.firstMatch(lines[i]);
        if (candidate != null) { match = candidate; lineIndex = i; break; }
      }
      if (match == null) continue;
      final m = match;
      double seconds(int h, int min, int sec, int milli) {
        final ms = m.group(milli)!.padRight(3,'0').substring(0,3);
        return int.parse(m.group(h)!) * 3600 + int.parse(m.group(min)!) * 60 +
          int.parse(m.group(sec)!) + int.parse(ms) / 1000.0;
      }
      final start = seconds(1,2,3,4), end = seconds(5,6,7,8);
      final body = lines.skip(lineIndex + 1).join('\n').trim()
        .replaceAll(RegExp(r'<br\s*/?>',caseSensitive:false),'\n');
      if (body.isNotEmpty && end > start) result.add(Cue(start,end,body));
    }
    result.sort((a,b) => a.start.compareTo(b.start));
    return result;
  }

  Future<void> _seek(int i) async {
    final p = _player;
    if (p == null || !p.value.isInitialized) { _msg('အရင်ဆုံး Video ဖိုင်ဖွင့်ပါ။'); return; }
    await p.seekTo(Duration(milliseconds: (_cues[i].start * 1000).round()));
    if (mounted) setState(() => _active = i);
  }

  Future<void> _edit(int i) async {
    final cue = _cues[i];
    final text = TextEditingController(text: cue.text);
    final start = TextEditingController(text: cue.start.toStringAsFixed(3));
    final end = TextEditingController(text: cue.end.toStringAsFixed(3));
    void br() {
      final v = text.value, sel = text.selection;
      final a = sel.isValid ? sel.start : v.text.length;
      final b = sel.isValid ? sel.end : v.text.length;
      text.value = TextEditingValue(text: v.text.replaceRange(a,b,'\n'),
        selection: TextSelection.collapsed(offset:a+1));
    }
    await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: Text('Subtitle ' + (i+1).toString() + ' ပြင်ရန်'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller:text,minLines:3,maxLines:7,
          decoration: const InputDecoration(labelText:'Subtitle စာသား',
            hintText:'စာကြောင်းခွဲလိုသောနေရာတွင် cursor ချပြီး BR နှိပ်ပါ။',border:OutlineInputBorder())),
        Align(alignment:Alignment.centerLeft,child:TextButton.icon(
          onPressed:br,icon:const Icon(Icons.keyboard_return),label:const Text('BR စာကြောင်းခွဲထည့်ရန်'))),
        Row(children:[
          Expanded(child:TextField(controller:start,keyboardType:const TextInputType.numberWithOptions(decimal:true),
            decoration:const InputDecoration(labelText:'Start (sec)'))),
          const SizedBox(width:10),
          Expanded(child:TextField(controller:end,keyboardType:const TextInputType.numberWithOptions(decimal:true),
            decoration:const InputDecoration(labelText:'End (sec)'))),
        ]),
        const SizedBox(height:5),
        const Text('SRT ထဲတွင် BR ကို ပုံမှန် line break အဖြစ် သိမ်းပါမည်။',
          style:TextStyle(fontSize:11,color:Color(0xFF929BAD))),
      ])),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('မသိမ်းပါ')),
        FilledButton(onPressed:(){
          final s=double.tryParse(start.text.trim()), e=double.tryParse(end.text.trim());
          if(s==null||e==null||s<0||e<=s||text.text.trim().isEmpty){_msg('စာသားနဲ့ အချိန်ကို စစ်ဆေးပါ။');return;}
          _rememberUndo();
          setState((){
            cue.start=s; cue.end=e;
            cue.text=text.text.trim().replaceAll(RegExp(r'<br\s*/?>',caseSensitive:false),'\n');
            cue.edited = true;
            _cues.sort((a,b)=>a.start.compareTo(b.start)); _active=-1;
            _autoSaveProject();
          });
          Navigator.pop(ctx);
        },child:const Text('သိမ်းမည်')),
      ],
    ));
    text.dispose(); start.dispose(); end.dispose();
  }

  String _clock(Duration d) {
    String two(int n)=>n.toString().padLeft(2,'0');
    return d.inHours>0 ? two(d.inHours)+':'+two(d.inMinutes.remainder(60))+':'+two(d.inSeconds.remainder(60))
      : two(d.inMinutes)+':'+two(d.inSeconds.remainder(60));
  }
  String _stamp(double sec) {
    final ms=(sec*1000).round(), h=ms~/3600000, m=(ms~/60000)%60, s=(ms~/1000)%60, milli=ms%1000;
    String two(int n)=>n.toString().padLeft(2,'0');
    return two(h)+':'+two(m)+':'+two(s)+','+milli.toString().padLeft(3,'0');
  }
  Future<void> _export() => _exportAs('srt');
  void _msg(String s) {
    if(!mounted)return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s),behavior:SnackBarBehavior.floating));
  }

  @override
  Widget build(BuildContext context) {
    final p = _player, v = _value;
    final subtitle = _active >= 0 && _active < _cues.length ? _cues[_active].text : '';

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('HK SUBTITLE EDITOR',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1)),
            Text('Video + SRT Player & Editor',
                style: TextStyle(fontSize: 11, color: Color(0xFF929BAD))),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Video ရွေးရန်',
            onPressed: _pickVideo,
            icon: const Icon(Icons.video_library_outlined),
          ),
          IconButton(
            tooltip: 'SRT ဖွင့်ရန်',
            onPressed: _pickSrt,
            icon: const Icon(Icons.subtitles_outlined),
          ),
          IconButton(
            tooltip: 'SRT သိမ်းရန်',
            onPressed: _cues.isEmpty ? null : _export,
            icon: const Icon(Icons.save_alt_rounded),
          ),
        ],
      ),
      drawer: Drawer(
        backgroundColor: const Color(0xFF100B20),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DrawerHeader(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF32165F), Color(0xFF171026)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Icon(Icons.subtitles_rounded, size: 38, color: Color(0xFFBFA9FF)),
                    SizedBox(height: 10),
                    Text('HK SUBTITLE EDITOR',
                      style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
                    Text('Video + SRT Player & Editor',
                      style: TextStyle(fontSize: 11, color: Color(0xFFB8AECF))),
                  ],
                ),
              ),
              _menuItem(Icons.movie_outlined, 'Editor', 0),
              _menuItem(Icons.timeline, 'Subtitle Timeline', 1),
              _menuItem(Icons.palette_outlined, 'Style Preview', 2),
              _menuItem(Icons.tune, 'Editing Tools', 3),
            ],
          ),
        ),
      ),
      body: _selectedTab == 0 ? DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFF100B20), Color(0xFF090713), Color(0xFF070610)],
          ),
        ),
        child: SafeArea(
        child: Column(
          children: [
            if (_watchHistory.isNotEmpty) _historyPanel(),
            // Video and SRT actions are icon-only buttons beside Save in the app bar.
            if (_videoFile != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                child: _fileLabel(Icons.movie_outlined, _videoFile!.name),
              ),
            if (_srtFile != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                child: _fileLabel(Icons.subtitles_outlined, _srtFile!.name),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
              child: Container(
                width: double.infinity,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF6334B8), width: 1.1),
                  boxShadow: const [BoxShadow(color: Color(0x222D0B68), blurRadius: 22, spreadRadius: 1)],
                ),
                child: p == null
                    ? const AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.play_circle_outline, size: 42, color: Color(0xFF777F91)),
                              SizedBox(height: 6),
                              Text('Video ကို ဒီနေရာမှာ ဖွင့်ပါ',
                                  style: TextStyle(color: Color(0xFF929BAD))),
                            ],
                          ),
                        ),
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AspectRatio(
                            aspectRatio: v != null && v.isInitialized && v.aspectRatio > 0
                                ? v.aspectRatio : 16 / 9,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Positioned.fill(
                                  child: VlcPlayer(
                                    controller: p,
                                    aspectRatio: v != null && v.isInitialized && v.aspectRatio > 0
                                        ? v.aspectRatio : 16 / 9,
                                    placeholder: Center(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 42),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const LinearProgressIndicator(
                                              minHeight: 4,
                                              backgroundColor: Color(0xFF303747),
                                              color: Color(0xFF9B8CFF),
                                            ),
                                            const SizedBox(height: 12),
                                            Text(
                                              'Video ဖွင့်နေပါသည်…',
                                              style: const TextStyle(
                                                color: Color(0xFFADB5C5),
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (v != null && v.isInitialized && subtitle.isNotEmpty)
                                  Positioned(
                                    left: 10,
                                    right: 10,
                                    bottom: 10,
                                    child: IgnorePointer(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.78),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          subtitle,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: _previewFontSize,
                                            height: 1.3,
                                            color: _previewColor,
                                            fontWeight: FontWeight.w700,
                                            shadows: [Shadow(blurRadius: 3, color: Colors.black)],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 5, 10, 5),
                            child: Column(
                              children: [
                                Slider(
                                  value: v != null && v.duration.inMilliseconds > 0
                                      ? (v.position.inMilliseconds / v.duration.inMilliseconds).clamp(0.0, 1.0).toDouble()
                                      : 0.0,
                                  onChanged: v != null && v.duration.inMilliseconds > 0
                                      ? (progress) => p.seekTo(Duration(
                                          milliseconds: (v.duration.inMilliseconds * progress).round(),
                                        ))
                                      : null,
                                ),
                                Row(
                                  children: [
                                    Text(_clock(v?.position ?? Duration.zero),
                                        style: const TextStyle(fontSize: 10, color: Color(0xFFADB5C5))),
                                    const Spacer(),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                                      onPressed: v == null || !v.isInitialized ? null : () {
                                        final t = v.position - const Duration(seconds: 5);
                                        p.seekTo(t < Duration.zero ? Duration.zero : t);
                                      },
                                      icon: const Icon(Icons.replay_5_rounded, size: 20),
                                    ),
                                    IconButton.filledTonal(
                                      visualDensity: VisualDensity.compact,
                                      constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
                                      onPressed: v == null || !v.isInitialized ? null : () {
                                        if (v.isPlaying) {
                                          p.pause();
                                        } else {
                                          p.play();
                                        }
                                      },
                                      icon: Icon(v?.isPlaying == true ? Icons.pause_rounded : Icons.play_arrow_rounded),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                                      onPressed: v == null || !v.isInitialized ? null : () => p.seekTo(v.position + const Duration(seconds: 5)),
                                      icon: const Icon(Icons.forward_5_rounded, size: 20),
                                    ),
                                    const Spacer(),
                                    Text(_clock(v?.duration ?? Duration.zero),
                                        style: const TextStyle(fontSize: 10, color: Color(0xFFADB5C5))),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 3, 12, 2),
              child: Row(
                children: [
                  Expanded(
                    child: Text(_status,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xFF9EA7B8), fontSize: 11)),
                  ),
                  if (_cues.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => setState(() => _showAll = !_showAll),
                      icon: Icon(_showAll ? Icons.filter_list_off : Icons.filter_list, size: 17),
                      label: Text(_showAll ? 'အားလုံး' : 'လက်ရှိ'),
                    ),
                  if (_cues.isNotEmpty)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: _export,
                      icon: const Icon(Icons.save_alt_rounded, size: 20),
                    ),
                ],
              ),
            ),
            if (_selectMode) Padding(padding:const EdgeInsets.symmetric(horizontal:14),child:Row(children:[
              Text(_selectedCues.length.toString()+' selected'),const Spacer(),
              TextButton(onPressed:_multiEdit,child:const Text('Edit selected')),
              TextButton(onPressed:()=>setState(()=>_selectMode=false),child:const Text('Done')),
            ])),
            if (_cues.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'SUBTITLES',
                        style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1, color: Color(0xFFBFA9FF), fontSize: 11),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFF7136D8), Color(0xFF4B20A8)]),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [BoxShadow(color: Color(0x443F13A0), blurRadius: 12)],
                      ),
                      child: Text(
                        '${_cues.where((cue) => cue.edited).length} / ${_cues.length} EDITED',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: .4),
                      ),
                    ),
                  ],
                ),
              ),
            if (_cues.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: _cues.isEmpty ? 0 : _cues.where((cue) => cue.edited).length / _cues.length,
                    minHeight: 4,
                    backgroundColor: const Color(0xFF28213D),
                    color: const Color(0xFF9B55FF),
                  ),
                ),
              ),
            // Only this lower section scrolls. The video remains pinned above.
            Expanded(
              child: _cues.isEmpty
                  ? const Center(
                      child: Text('Video နဲ့ SRT ဖိုင်ကို ရွေးပါ။',
                          style: TextStyle(color: Color(0xFF929BAD))),
                    )
                  : !_showAll
                      ? (_active >= 0
                          ? ListView(
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
                              children: [_cueTile(_active)],
                            )
                          : const Center(
                              child: Text('လက်ရှိ subtitle မရှိသေးပါ။ Video ကို ဖွင့်ပါ။',
                                  style: TextStyle(color: Color(0xFF929BAD))),
                            ))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
                          itemCount: _cues.length,
                          itemBuilder: (context, index) => _cueTile(index),
                        ),
            ),
          ],
        ),
      ),
      ) : _navigationPage(),
    );
  }

  Widget _historyPanel() {
    final recent = _watchHistory.take(5).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 3),
      child: Container(
        decoration: BoxDecoration(color:const Color(0xFF151923),
          borderRadius:BorderRadius.circular(12),
          border:Border.all(color:const Color(0xFF282E3B))),
        child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Padding(padding:EdgeInsets.fromLTRB(12,10,12,4),
            child:Text('CONTINUE WATCHING  •  HISTORY',
              style:TextStyle(fontSize:11,fontWeight:FontWeight.w900,letterSpacing:0.8,
                color:Color(0xFFB7AEFF)))),
          ...recent.map((entry) {
            final progress = entry.duration > 0
              ? (entry.position / entry.duration).clamp(0.0,1.0).toDouble() : 0.0;
            final label = entry.completed ? 'ပြီးဆုံး' :
              'ဆက်ကြည့်ရန်  •  ${_clock(Duration(seconds:entry.position.floor()))}';
            return ListTile(
              dense:true, visualDensity:VisualDensity.compact,
              leading:Icon(entry.completed ? Icons.check_circle_outline : Icons.play_circle_outline,
                color:entry.completed ? const Color(0xFF69C69A) : const Color(0xFFB7AEFF)),
              title:Text(entry.name,maxLines:1,overflow:TextOverflow.ellipsis,
                style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700)),
              subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text(label,style:const TextStyle(fontSize:10,color:Color(0xFF929BAD))),
                if (!entry.completed && entry.duration > 0)
                  Padding(padding:const EdgeInsets.only(top:4),
                    child:LinearProgressIndicator(value:progress,minHeight:3,
                      backgroundColor:const Color(0xFF303747))),
              ]),
              trailing:IconButton(tooltip:'ပြန်ဖွင့်ရန်',onPressed:()=>_resumeEntry(entry),
                icon:const Icon(Icons.play_arrow_rounded)),
              onTap:()=>_resumeEntry(entry),
            );
          }),
        ]),
      ),
    );
  }

  Widget _fileLabel(IconData icon,String name)=>Container(
    padding:const EdgeInsets.symmetric(horizontal:12,vertical:9),
    decoration:BoxDecoration(color:const Color(0xFF151923),borderRadius:BorderRadius.circular(10),
      border:Border.all(color:const Color(0xFF282E3B))),
    child:Row(children:[Icon(icon,size:17,color:const Color(0xFFB7AEFF)),const SizedBox(width:9),
      Expanded(child:Text(name,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:12)))]),
  );

  Widget _cueTile(int i) {
    final c=_cues[i], active=i==_active;
    final selected=_selectedCues.contains(i);
    return Card(color:active?const Color(0xFF34205C):const Color(0xFF171426),
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16),
        side:BorderSide(color:active?const Color(0xFFB16BFF):const Color(0xFF302747), width:active?1.3:0.8)),
      child:ListTile(onTap:()=>_selectMode?_toggleSelection(i):_seek(i),onLongPress:()=>setState(()=>_selectMode=true),contentPadding:const EdgeInsets.fromLTRB(13,5,5,5),
        leading:_selectMode?Checkbox(value:selected,onChanged:(_)=>_toggleSelection(i)):Container(width:32,height:32,alignment:Alignment.center,
          decoration:BoxDecoration(
            gradient: active
              ? const LinearGradient(colors:[Color(0xFF9B55FF),Color(0xFF5725B8)])
              : null,
            color:active?null:const Color(0xFF29223D),
            borderRadius:BorderRadius.circular(10)),
          child:Text((i+1).toString(),style:const TextStyle(fontSize:11,fontWeight:FontWeight.w800))),
        title:Text(c.text,maxLines:4,overflow:TextOverflow.ellipsis,style:TextStyle(height:1.4,
          fontWeight:active?FontWeight.w800:FontWeight.w500,color:active?Colors.white:const Color(0xFFE2E5ED))),
        subtitle:Padding(padding:const EdgeInsets.only(top:5),child:Text(_stamp(c.start)+'  →  '+_stamp(c.end),
          style:const TextStyle(fontSize:10,color:Color(0xFF929BAD)))),
        trailing:Row(mainAxisSize:MainAxisSize.min,children:[
          if(!_selectMode)IconButton(onPressed:()=>_edit(i),icon:const Icon(Icons.edit_outlined,size:19)),
          if(!_selectMode)IconButton(onPressed:()=>setState(()=>_selectMode=true),icon:const Icon(Icons.checklist,size:19)),
        ]),
      ));
  }
}
