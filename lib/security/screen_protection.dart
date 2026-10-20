import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// نوع التهديد المكتشف.
enum ThreatKind {
  /// تسجيل شاشة نشط (أندرويد 15+ عبر addScreenRecordingCallback).
  recording,
  /// شاشة خارجية / عرض متزامن (Cast / HDMI / Presentation Display).
  externalDisplay,
  /// محاولة لقطة شاشة (أندرويد 14+ عبر ScreenCaptureCallback).
  screenshot,
}

class ThreatEvent {
  final ThreatKind kind;
  final bool active;
  const ThreatEvent(this.kind, this.active);
  @override
  String toString() => 'ThreatEvent($kind, active: $active)';
}

/// واجهة المنصة (قناة أندرويد الحقيقية أو تنفيذ وهمي في الاختبارات).
abstract class ProtectionPlatform {
  /// يفعّل FLAG_SECURE ويُرجع true فقط إذا تأكد أندرويد أن العلم مُطبَّق فعلاً.
  Future<bool> enable();
  Future<void> disable();

  /// الحالة الحالية للتهديدات: {'recording': bool, 'externalDisplay': bool}.
  Future<Map<String, bool>> status();
  Stream<ThreatEvent> get events;
}

class MethodChannelProtectionPlatform implements ProtectionPlatform {
  static const _method = MethodChannel('maqlama/screen_protection');
  static const _events = EventChannel('maqlama/screen_protection/events');

  @override
  Future<bool> enable() async {
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      return (await _method.invokeMethod<bool>('enable')) ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> disable() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _method.invokeMethod<void>('disable');
    } on PlatformException {
      // لا شيء: حتى لو فشل، onDestroy الأصلي يمسح العلم.
    } on MissingPluginException {
      // ignore
    }
  }

  @override
  Future<Map<String, bool>> status() async {
    if (defaultTargetPlatform != TargetPlatform.android) return const {};
    try {
      final r = await _method.invokeMethod<Map<dynamic, dynamic>>('status');
      return {
        'recording': r?['recording'] == true,
        'externalDisplay': r?['externalDisplay'] == true,
      };
    } on PlatformException {
      return const {};
    } on MissingPluginException {
      return const {};
    }
  }

  @override
  Stream<ThreatEvent> get events {
    if (defaultTargetPlatform != TargetPlatform.android) return const Stream.empty();
    return _events.receiveBroadcastStream().map<ThreatEvent?>((dynamic e) {
      if (e is! Map) return null;
      final active = e['active'] == true;
      switch (e['type']) {
        case 'recording':
          return ThreatEvent(ThreatKind.recording, active);
        case 'externalDisplay':
          return ThreatEvent(ThreatKind.externalDisplay, active);
        case 'screenshot':
          return ThreatEvent(ThreatKind.screenshot, true);
      }
      return null;
    }).where((e) => e != null).cast<ThreatEvent>();
  }
}

/// يدير حماية الشاشة بعدّاد مالكين (reference counting):
///  • FLAG_SECURE يُفعَّل عند أول شاشة محمية ويُزال عند خروج آخر شاشة محمية.
///  • الشاشات المتداخلة (محمية فوق محمية) لا تُلغي حماية بعضها عند الإغلاق.
///  • "Fail-closed": إذا لم يتأكد التفعيل تُرجع acquire القيمة false ولا يجوز تشغيل الفيديو.
class ScreenProtection {
  ScreenProtection(this._platform);
  static final ScreenProtection instance = ScreenProtection(MethodChannelProtectionPlatform());

  final ProtectionPlatform _platform;
  final Set<Object> _owners = {};
  bool _applied = false;
  bool _recording = false;
  bool _externalDisplay = false;
  StreamSubscription<ThreatEvent>? _sub;
  final StreamController<ThreatEvent> _out = StreamController<ThreatEvent>.broadcast();
  Future<void> _queue = Future<void>.value();

  bool get isApplied => _applied;
  int get ownerCount => _owners.length;
  bool get recordingActive => _recording;
  bool get externalDisplayActive => _externalDisplay;
  bool get threatActive => _recording || _externalDisplay;
  Stream<ThreatEvent> get events => _out.stream;

  // تسلسل العمليات حتى لا يتداخل enable/disable عند الدخول والخروج السريع.
  Future<T> _serial<T>(Future<T> Function() op) {
    final c = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        c.complete(await op());
      } catch (e, s) {
        c.completeError(e, s);
      }
    });
    return c.future;
  }

  /// يطلب الحماية لصالح [owner]. يُرجع true فقط إذا تأكد تفعيل FLAG_SECURE.
  Future<bool> acquire(Object owner) => _serial<bool>(() async {
        _owners.add(owner);
        if (!_applied) {
          var ok = false;
          try {
            ok = await _platform.enable();
          } catch (_) {
            ok = false;
          }
          if (!ok) {
            _owners.remove(owner);
            return false; // fail-closed
          }
          _applied = true;
          _sub = _platform.events.listen(_onEvent, onError: (Object _) {});
          // حالة التهديدات الحالية قبل أي حدث: تسجيل/شاشة خارجية قائمة أصلاً عند فتح الشاشة.
          try {
            final st = await _platform.status();
            _recording = _recording || st['recording'] == true;
            _externalDisplay = _externalDisplay || st['externalDisplay'] == true;
          } catch (_) {}
        }
        return true;
      });

  /// يحرّر حماية [owner]؛ عند آخر مالك يُزال FLAG_SECURE ويُوقف الرصد.
  Future<void> release(Object owner) => _serial<void>(() async {
        if (!_owners.remove(owner)) return;
        if (_owners.isEmpty && _applied) {
          await _sub?.cancel();
          _sub = null;
          _recording = false;
          _externalDisplay = false;
          _applied = false;
          await _platform.disable();
        }
      });

  void _onEvent(ThreatEvent e) {
    if (e.kind == ThreatKind.recording) _recording = e.active;
    if (e.kind == ThreatKind.externalDisplay) _externalDisplay = e.active;
    _out.add(e);
  }

  /// للاختبار/التجربة (QA) فقط: يحاكي وصول حدث تهديد. لا يُستدعى في مسار الإنتاج.
  void simulateThreat(ThreatEvent e) => _onEvent(e);
}
