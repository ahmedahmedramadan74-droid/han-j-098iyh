import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:maqlama/security/screen_protection.dart';

class FakePlatform implements ProtectionPlatform {
  bool enableResult = true;
  int enableCalls = 0;
  int disableCalls = 0;
  bool flagSet = false;
  Map<String, bool> initialStatus = const {};
  final StreamController<ThreatEvent> ctrl = StreamController<ThreatEvent>.broadcast();

  @override
  Future<bool> enable() async {
    enableCalls++;
    await Future<void>.delayed(const Duration(milliseconds: 5));
    if (enableResult) flagSet = true;
    return enableResult;
  }

  @override
  Future<void> disable() async {
    disableCalls++;
    await Future<void>.delayed(const Duration(milliseconds: 5));
    flagSet = false;
  }

  @override
  Future<Map<String, bool>> status() async => initialStatus;

  @override
  Stream<ThreatEvent> get events => ctrl.stream;
}

void main() {
  late FakePlatform platform;
  late ScreenProtection prot;
  setUp(() {
    platform = FakePlatform();
    prot = ScreenProtection(platform);
  });

  test('acquire enables FLAG_SECURE once and release clears it', () async {
    final a = Object();
    expect(await prot.acquire(a), isTrue);
    expect(platform.flagSet, isTrue);
    expect(prot.isApplied, isTrue);
    await prot.release(a);
    expect(platform.flagSet, isFalse);
    expect(prot.isApplied, isFalse);
    expect(platform.enableCalls, 1);
    expect(platform.disableCalls, 1);
  });

  test('fail-closed: when native enable fails, acquire returns false and nothing stays applied', () async {
    platform.enableResult = false;
    final a = Object();
    expect(await prot.acquire(a), isFalse);
    expect(prot.isApplied, isFalse);
    expect(prot.ownerCount, 0);
  });

  test('nested protected screens: flag stays until the LAST owner leaves', () async {
    final a = Object(), b = Object();
    await prot.acquire(a);
    await prot.acquire(b);
    expect(platform.enableCalls, 1);
    await prot.release(b);
    expect(platform.flagSet, isTrue, reason: 'screen A is still open');
    await prot.release(a);
    expect(platform.flagSet, isFalse);
  });

  test('rapid enter/exit does not leave the flag set (serialized operations)', () async {
    final a = Object();
    final f1 = prot.acquire(a);
    final f2 = prot.release(a); // خروج فوري قبل اكتمال التفعيل
    await Future.wait<dynamic>([f1, f2]);
    expect(platform.flagSet, isFalse);
    expect(prot.ownerCount, 0);
  });

  test('releasing an unknown owner is a no-op', () async {
    final a = Object();
    await prot.acquire(a);
    await prot.release(Object());
    expect(platform.flagSet, isTrue);
    await prot.release(a);
  });

  test('threat events are forwarded and tracked while protected', () async {
    final a = Object();
    await prot.acquire(a);
    final seen = <ThreatEvent>[];
    final sub = prot.events.listen(seen.add);
    platform.ctrl.add(const ThreatEvent(ThreatKind.recording, true));
    await Future<void>.delayed(Duration.zero);
    expect(prot.recordingActive, isTrue);
    expect(prot.threatActive, isTrue);
    platform.ctrl.add(const ThreatEvent(ThreatKind.recording, false));
    await Future<void>.delayed(Duration.zero);
    expect(prot.threatActive, isFalse);
    expect(seen.length, 2);
    await sub.cancel();
    await prot.release(a);
  });

  test('threat state is reset when protection is released', () async {
    final a = Object();
    await prot.acquire(a);
    platform.ctrl.add(const ThreatEvent(ThreatKind.externalDisplay, true));
    await Future<void>.delayed(Duration.zero);
    expect(prot.externalDisplayActive, isTrue);
    await prot.release(a);
    expect(prot.externalDisplayActive, isFalse);
  });

  test('events after release are ignored (no stale subscription)', () async {
    final a = Object();
    await prot.acquire(a);
    await prot.release(a);
    platform.ctrl.add(const ThreatEvent(ThreatKind.recording, true));
    await Future<void>.delayed(Duration.zero);
    expect(prot.recordingActive, isFalse);
  });

  test('a recording that is already active when the screen opens is seen immediately', () async {
    platform.initialStatus = const {'recording': true, 'externalDisplay': false};
    final a = Object();
    expect(await prot.acquire(a), isTrue);
    expect(prot.threatActive, isTrue);
    expect(prot.recordingActive, isTrue);
    await prot.release(a);
    expect(prot.threatActive, isFalse);
  });

  test('re-acquire after release enables again', () async {
    final a = Object();
    await prot.acquire(a);
    await prot.release(a);
    expect(await prot.acquire(a), isTrue);
    expect(platform.enableCalls, 2);
    await prot.release(a);
  });
}
