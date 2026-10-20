import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/config.dart';
import 'core/theme.dart';
import 'data/api_repository.dart';
import 'data/demo_repository.dart';
import 'data/repository.dart';
import 'screens/login_screen.dart';
import 'screens/shell.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  var device = prefs.getString('device_id');
  if (device == null) {
    device = 'dev-${Random().nextInt(1 << 31)}-${DateTime.now().millisecondsSinceEpoch}';
    await prefs.setString('device_id', device);
  }
  final Repository repo = AppConfig.useDemoData ? DemoRepository() : ApiRepository();
  runApp(ChangeNotifierProvider(
    create: (_) => AppState(repo, prefs, device!),
    child: const MaqlamaApp(),
  ));
}

class MaqlamaApp extends StatelessWidget {
  const MaqlamaApp({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return MaterialApp(
      title: 'مَقْلَمَة',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // اتجاه RTL إجباري لكل الواجهات
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: s.themeMode,
      home: s.user == null ? const LoginScreen() : const HomeShell(),
    );
  }
}
