import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../security/screen_protection.dart';

enum PlayerPhase { preparing, ready, blocked, protectionFailed, error }

/// شاشة تشغيل فيديو محمية:
///  1) تطلب FLAG_SECURE قبل تحميل الفيديو؛ إن لم يتأكد التفعيل لا يُشغَّل شيء (fail-closed).
///  2) عند اكتشاف تسجيل/شاشة خارجية/لقطة: يُوقَف الفيديو ويُخفى فوراً، ولا يُستأنف تلقائياً.
///  3) عند الذهاب للخلفية: يُوقَف ويُخفى. 4) عند الخروج: تُحرَّر الحماية (عدّاد مالكين).
class ProtectedVideoScreen extends StatefulWidget {
  final Lesson lesson;
  final ScreenProtection? protection; // قابل للحقن في الاختبارات
  const ProtectedVideoScreen({super.key, required this.lesson, this.protection});
  @override
  State<ProtectedVideoScreen> createState() => _ProtectedVideoScreenState();
}

class _ProtectedVideoScreenState extends State<ProtectedVideoScreen> with WidgetsBindingObserver {
  late final ScreenProtection _prot = widget.protection ?? ScreenProtection.instance;
  VideoPlayerController? _vc;
  StreamSubscription<ThreatEvent>? _sub;
  PlayerPhase _phase = PlayerPhase.preparing;
  String _reason = '';
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _sub = _prot.events.listen(_onThreat);
    _start();
  }

  Future<void> _start() async {
    final ok = await _prot.acquire(this);
    if (_disposed) return;
    if (!ok) {
      setState(() => _phase = PlayerPhase.protectionFailed);
      return;
    }
    // قد تكون هناك أصلاً شاشة خارجية/تسجيل قبل الدخول
    if (_prot.threatActive) {
      setState(() { _phase = PlayerPhase.blocked; _reason = _reasonFor(_prot.recordingActive ? ThreatKind.recording : ThreatKind.externalDisplay); });
      return;
    }
    try {
      final src = widget.lesson.source ?? '';
      final c = src.startsWith('http') ? VideoPlayerController.networkUrl(Uri.parse(src)) : VideoPlayerController.asset(src);
      _vc = c;
      await c.initialize();
      if (_disposed) return;
      if (_phase == PlayerPhase.blocked || _prot.threatActive) {
        // ظهر تهديد أثناء التحميل: لا نبدأ التشغيل
        if (_phase != PlayerPhase.blocked) setState(() { _phase = PlayerPhase.blocked; _reason = _reasonFor(_prot.recordingActive ? ThreatKind.recording : ThreatKind.externalDisplay); });
        return;
      }
      await c.play();
      setState(() => _phase = PlayerPhase.ready);
    } catch (e) {
      if (!_disposed) setState(() => _phase = PlayerPhase.error);
    }
  }

  String _reasonFor(ThreatKind k) {
    switch (k) {
      case ThreatKind.recording:
        return 'تم اكتشاف تسجيل للشاشة.';
      case ThreatKind.externalDisplay:
        return 'تم اكتشاف شاشة خارجية أو بث للشاشة.';
      case ThreatKind.screenshot:
        return 'تم اكتشاف محاولة لقطة شاشة.';
    }
  }

  void _onThreat(ThreatEvent e) {
    if (!e.active || _disposed) return; // نتفاعل عند ظهور التهديد فقط؛ الاستئناف يدوي
    _vc?.pause();
    setState(() { _phase = PlayerPhase.blocked; _reason = _reasonFor(e.kind); });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      // الخلفية/المهام الأخيرة/تعدد النوافذ: أوقف وأخفِ
      _vc?.pause();
      if (_phase == PlayerPhase.ready && !_disposed) {
        setState(() { _phase = PlayerPhase.blocked; _reason = 'تم إيقاف التشغيل لأن التطبيق خرج من الواجهة.'; });
      }
    }
  }

  void _resume() {
    if (_prot.threatActive) {
      setState(() => _reason = 'ما زال التهديد قائماً: ${_prot.recordingActive ? 'تسجيل الشاشة' : 'الشاشة الخارجية'}. أوقفه ثم حاول مجدداً.');
      return;
    }
    if (_vc != null && _vc!.value.isInitialized) {
      _vc!.play();
      setState(() => _phase = PlayerPhase.ready);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    _vc?.pause();
    _vc?.dispose();
    _prot.release(this); // يزيل FLAG_SECURE فقط إذا لم تبقَ شاشة محمية أخرى
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.lesson.title),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          if (kDebugMode)
            PopupMenuButton<ThreatKind>(
              tooltip: 'محاكاة تهديد (للتجربة فقط)',
              icon: const Icon(Icons.bug_report_outlined),
              onSelected: (k) => _prot.simulateThreat(ThreatEvent(k, true)),
              itemBuilder: (_) => const [
                PopupMenuItem(value: ThreatKind.recording, child: Text('محاكاة: تسجيل شاشة')),
                PopupMenuItem(value: ThreatKind.externalDisplay, child: Text('محاكاة: شاشة خارجية')),
                PopupMenuItem(value: ThreatKind.screenshot, child: Text('محاكاة: لقطة شاشة')),
              ],
            ),
        ],
      ),
      body: SafeArea(child: Center(child: _body())),
    );
  }

  Widget _body() {
    switch (_phase) {
      case PlayerPhase.preparing:
        return const CircularProgressIndicator();
      case PlayerPhase.protectionFailed:
        return _msg(Icons.shield_outlined, 'تعذّر تفعيل حماية الشاشة على هذا الجهاز، لذلك لن يُشغَّل المحتوى المحمي.');
      case PlayerPhase.error:
        return _msg(Icons.error_outline, 'تعذّر تحميل الفيديو.');
      case PlayerPhase.blocked:
        // لا يوجد VideoPlayer في الشجرة إطلاقاً أثناء الحجب → لا يُعرض أي إطار
        return Column(mainAxisSize: MainAxisSize.min, children: [
          _msg(Icons.visibility_off_outlined, 'تم إيقاف الفيديو وإخفاؤه لحماية المحتوى.\n$_reason'),
          FilledButton(onPressed: _resume, child: const Text('استئناف التشغيل')),
        ]);
      case PlayerPhase.ready:
        final c = _vc!;
        return Column(mainAxisSize: MainAxisSize.min, children: [
          AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)),
          VideoProgressIndicator(c, allowScrubbing: true, colors: const VideoProgressColors(playedColor: MQ.primary)),
          ValueListenableBuilder<VideoPlayerValue>(
            valueListenable: c,
            builder: (_, v, __) => IconButton(
              iconSize: 44,
              color: Colors.white,
              icon: Icon(v.isPlaying ? Icons.pause_circle : Icons.play_circle),
              onPressed: () => v.isPlaying ? c.pause() : c.play(),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text('محتوى محمي — يُمنع التصوير أو التسجيل', style: TextStyle(color: Colors.white54, fontSize: 12)),
          ),
        ]);
    }
  }

  Widget _msg(IconData i, String t) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, color: Colors.white70, size: 56),
          const SizedBox(height: 12),
          Text(t, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, height: 1.6)),
          const SizedBox(height: 16),
        ]),
      );
}
