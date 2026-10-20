import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/demo_repository.dart';
import '../data/repository.dart';
import '../models/models.dart';

class AppState extends ChangeNotifier {
  final Repository repo;
  final String deviceId;
  final SharedPreferences prefs;
  AppUser? user;
  ThemeMode themeMode;
  String? notice; // رسالة تظهر في شاشة الدخول (مثلاً: طُرد من جهاز آخر)
  Timer? _heartbeat;

  AppState(this.repo, this.prefs, this.deviceId)
      : themeMode = (prefs.getString('theme') == 'dark') ? ThemeMode.dark : ThemeMode.light;

  bool get isDemo => repo is DemoRepository;

  /// يُرجع نص الخطأ أو null عند النجاح.
  Future<String?> login(String login, String password) async {
    try {
      user = await repo.login(login, password, deviceId);
      notice = null;
      _startHeartbeat();
      notifyListeners();
      return null;
    } on AppError catch (e) {
      return e.message;
    } on PermissionDenied catch (e) {
      return e.message;
    }
  }

  Future<void> logout({String? because}) async {
    final u = user;
    _heartbeat?.cancel();
    user = null;
    notice = because;
    notifyListeners();
    if (u != null) await repo.logout(u);
  }

  void _startHeartbeat() {
    _heartbeat?.cancel();
    _heartbeat = Timer.periodic(const Duration(seconds: 10), (_) => checkSession());
  }

  /// جلسة الجهاز الواحد: لو دخل الطالب من جهاز آخر يُطرد هذا الجهاز.
  Future<void> checkSession() async {
    final u = user;
    if (u == null) return;
    final ok = await repo.isSessionActive(u, deviceId);
    if (!ok && user != null) {
      _heartbeat?.cancel();
      user = null;
      notice = 'تم تسجيل دخول حسابك من جهاز آخر، فتم إنهاء هذه الجلسة.';
      notifyListeners();
    }
  }

  Future<void> setTheme(ThemeMode m) async {
    themeMode = m;
    await prefs.setString('theme', m == ThemeMode.dark ? 'dark' : 'light');
    notifyListeners();
  }

  void updateUser(AppUser u) {
    user = u;
    notifyListeners();
  }

  @override
  void dispose() {
    _heartbeat?.cancel();
    super.dispose();
  }
}
