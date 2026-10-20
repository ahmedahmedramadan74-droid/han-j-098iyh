import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'admin_screens.dart';
import 'course_screens.dart';
import 'quiz_screens.dart';
import 'social_screens.dart';

enum ViewKey { dashboard, courses, paths, live, chat, students, manageTeachers, requests, manageCourses, managePaths, quizzes, profile, settings }

class _NavItem {
  final ViewKey key;
  final String label;
  final IconData icon;
  final bool Function(AppUser) visible;
  const _NavItem(this.key, this.label, this.icon, this.visible);
}

/// نفس قائمة التنقل الأصلية مع إخفاء حسب الدور (no-teacher / staff-only / admin-only).
final _items = <_NavItem>[
  _NavItem(ViewKey.dashboard, 'الرئيسية', Icons.speed, (u) => true),
  _NavItem(ViewKey.courses, 'الكورسات', Icons.menu_book, (u) => true),
  _NavItem(ViewKey.paths, 'المسارات التعليمية', Icons.route, (u) => !u.isTeacher),
  _NavItem(ViewKey.live, 'البث المباشر', Icons.podcasts, (u) => true),
  _NavItem(ViewKey.chat, 'الشات', Icons.forum, (u) => true),
  _NavItem(ViewKey.students, 'الطلاب', Icons.school, (u) => u.isStaff),
  _NavItem(ViewKey.manageTeachers, 'المدرّسون', Icons.co_present, (u) => u.isAdmin),
  _NavItem(ViewKey.requests, 'طلبات التسجيل', Icons.person_add_alt, (u) => u.isAdmin),
  _NavItem(ViewKey.manageCourses, 'إدارة الكورسات', Icons.folder_copy, (u) => u.isAdmin),
  _NavItem(ViewKey.managePaths, 'إدارة المسارات', Icons.account_tree, (u) => u.isAdmin),
  _NavItem(ViewKey.quizzes, 'الاختبارات', Icons.quiz, (u) => u.isStaff),
  _NavItem(ViewKey.profile, 'الملف الشخصي', Icons.badge, (u) => true),
  _NavItem(ViewKey.settings, 'الإعدادات', Icons.settings, (u) => true),
];

List<ViewKey> visibleViewsFor(AppUser u) => _items.where((i) => i.visible(u)).map((i) => i.key).toList();

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  ViewKey _view = ViewKey.dashboard;
  int _rev = 0; // لإعادة تحميل الصفحة الحالية

  void go(ViewKey k) {
    setState(() { _view = k; _rev++; });
    Navigator.maybePop(context); // يغلق الدرج
  }

  Widget _page(AppState s) {
    final u = s.user!;
    if (!visibleViewsFor(u).contains(_view)) return const EmptyState(icon: Icons.lock, text: 'غير مصرح');
    switch (_view) {
      case ViewKey.dashboard:
        return DashboardView(key: ValueKey('d$_rev'), onOpenCourses: () => setState(() => _view = ViewKey.courses));
      case ViewKey.courses:
        return CoursesView(key: ValueKey('c$_rev'));
      case ViewKey.paths:
        return PathsView(key: ValueKey('p$_rev'));
      case ViewKey.live:
        return LiveView(key: ValueKey('l$_rev'));
      case ViewKey.chat:
        return ChatListView(key: ValueKey('ch$_rev'));
      case ViewKey.students:
        return StudentsView(key: ValueKey('s$_rev'));
      case ViewKey.manageTeachers:
        return ManageTeachersView(key: ValueKey('t$_rev'));
      case ViewKey.requests:
        return RegistrationRequestsView(key: ValueKey('r$_rev'));
      case ViewKey.manageCourses:
        return ManageCoursesView(key: ValueKey('mc$_rev'));
      case ViewKey.managePaths:
        return ManagePathsView(key: ValueKey('mp$_rev'));
      case ViewKey.quizzes:
        return ManageQuizzesView(key: ValueKey('q$_rev'));
      case ViewKey.profile:
        return ProfileView(key: ValueKey('pr$_rev'));
      case ViewKey.settings:
        return SettingsView(key: ValueKey('se$_rev'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final u = s.user!;
    final item = _items.firstWhere((i) => i.key == _view);
    return Scaffold(
      appBar: AppBar(
        title: Text(item.label),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_none), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()))),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(gradient: MQ.gradient),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Image.asset('assets/images/logo.png', height: 48),
                const SizedBox(height: 10),
                Text(u.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                Text(roleLabel(u.role), style: const TextStyle(color: Colors.white70)),
              ]),
            ),
            Expanded(
              child: ListView(children: [
                for (final i in _items.where((i) => i.visible(u)))
                  ListTile(leading: Icon(i.icon), title: Text(i.label), selected: i.key == _view, onTap: () => go(i.key)),
              ]),
            ),
            ListTile(leading: const Icon(Icons.logout, color: MQ.danger), title: const Text('تسجيل الخروج'), onTap: () => context.read<AppState>().logout()),
          ]),
        ),
      ),
      body: Column(children: [
        if (s.isDemo) const DemoBanner(),
        Expanded(child: _page(s)),
      ]),
    );
  }
}
