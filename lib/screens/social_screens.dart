import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../data/demo_repository.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'protected_video_screen.dart';

class LiveView extends StatefulWidget {
  const LiveView({super.key});
  @override
  State<LiveView> createState() => _LiveViewState();
}

class _LiveViewState extends State<LiveView> {
  int _rev = 0;
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final u = s.user!;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: u.isStaff ? FloatingActionButton.extended(onPressed: () => _start(context, s), icon: const Icon(Icons.podcasts), label: const Text('بدء بث')) : null,
      body: AsyncBody<List<LiveStream>>(
        key: ValueKey(_rev),
        future: s.repo.liveStreams(u),
        builder: (c, list) => list.isEmpty
            ? const EmptyState(icon: Icons.podcasts, text: 'لا يوجد بث مباشر حالياً')
            : ListView(padding: const EdgeInsets.all(12), children: [
                for (final l in list)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.circle, color: MQ.danger, size: 14),
                      title: Text(l.title),
                      subtitle: const Text('مباشر الآن — البث محمي ضد التسجيل'),
                      // البث المباشر يمرّ عبر نفس شاشة الحماية
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProtectedVideoScreen(lesson: Lesson(id: l.id, courseId: l.courseId ?? '', title: l.title, type: LessonType.video, source: l.url)))),
                      trailing: u.isStaff ? IconButton(icon: const Icon(Icons.stop_circle_outlined, color: MQ.danger), onPressed: () async { await guarded(context, () => s.repo.stopLive(u, l.id), ok: 'تم إنهاء البث'); setState(() => _rev++); }) : null,
                    ),
                  ),
              ]),
      ),
    );
  }

  Future<void> _start(BuildContext context, AppState s) async {
    final courses = await s.repo.myCourses(s.user!);
    if (courses.isEmpty || !context.mounted) return;
    final title = TextEditingController();
    var cid = courses.first.id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('بدء بث مباشر'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان البث')),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(value: cid, items: [for (final c in courses) DropdownMenuItem(value: c.id, child: Text(c.title))], onChanged: (v) => set(() => cid = v ?? cid)),
            const SizedBox(height: 8),
            const Text('في الوضع التجريبي يُستخدم فيديو تجريبي بدل رابط HLS.', style: TextStyle(fontSize: 12, color: MQ.muted)),
          ]),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('بدء'))],
        ),
      ),
    );
    if (ok != true || title.text.trim().isEmpty) return;
    await guarded(context, () => s.repo.startLive(s.user!, title: title.text.trim(), courseId: cid, url: ''), ok: 'بدأ البث');
    setState(() => _rev++);
  }
}

class ChatListView extends StatelessWidget {
  const ChatListView({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return AsyncBody<List<Course>>(
      future: s.repo.myCourses(s.user!),
      builder: (c, list) => list.isEmpty
          ? const EmptyState(icon: Icons.forum_outlined, text: 'لا توجد دردشات — سجّل في كورس أولاً')
          : ListView(padding: const EdgeInsets.all(12), children: [
              for (final co in list)
                Card(child: ListTile(leading: const Icon(Icons.forum, color: MQ.primary), title: Text(co.title), subtitle: const Text('دردشة الكورس'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoomScreen(course: co))))),
            ]),
    );
  }
}

class ChatRoomScreen extends StatefulWidget {
  final Course course;
  const ChatRoomScreen({super.key, required this.course});
  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _text = TextEditingController();
  int _rev = 0;
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final u = s.user!;
    return Scaffold(
      appBar: AppBar(title: Text('دردشة: ${widget.course.title}'), actions: [
        if (u.isStaff)
          FutureBuilder<bool>(
            future: s.repo.chatIsOpen(u, widget.course.id),
            builder: (c, snap) => Switch(value: snap.data ?? true, onChanged: (v) async { await guarded(context, () => s.repo.setChatOpen(u, widget.course.id, v), ok: v ? 'فُتحت الدردشة' : 'أُغلقت الدردشة'); setState(() => _rev++); }),
          ),
      ]),
      body: Column(children: [
        Expanded(
          child: AsyncBody<List<ChatMessage>>(
            key: ValueKey(_rev),
            future: s.repo.chatMessages(u, widget.course.id),
            builder: (c, msgs) => msgs.isEmpty
                ? const EmptyState(icon: Icons.chat_bubble_outline, text: 'لا توجد رسائل')
                : ListView(padding: const EdgeInsets.all(12), children: [
                    for (final m in msgs)
                      Card(
                        color: m.pinned ? MQ.primarySoft : null,
                        child: ListTile(
                          leading: m.pinned ? const Icon(Icons.push_pin, color: MQ.primary) : null,
                          title: Text('${m.userName} • ${roleLabel(m.userRole)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          subtitle: Text(m.text, style: const TextStyle(color: MQ.text)),
                          trailing: PopupMenuButton<String>(
                            onSelected: (v) async {
                              if (v == 'pin') await guarded(context, () => s.repo.pinChatMessage(u, m.id, !m.pinned));
                              if (v == 'del') await guarded(context, () => s.repo.deleteChatMessage(u, m.id));
                              setState(() => _rev++);
                            },
                            itemBuilder: (_) => [
                              if (u.isStaff) PopupMenuItem(value: 'pin', child: Text(m.pinned ? 'إلغاء التثبيت' : 'تثبيت')),
                              if (u.isStaff || m.userId == u.id) const PopupMenuItem(value: 'del', child: Text('حذف')),
                            ],
                          ),
                        ),
                      ),
                  ]),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              Expanded(child: TextField(controller: _text, decoration: const InputDecoration(hintText: 'اكتب رسالة...'))),
              IconButton(icon: const Icon(Icons.send, color: MQ.primary), onPressed: () async {
                final t = _text.text;
                _text.clear();
                await guarded(context, () => s.repo.sendChatMessage(u, widget.course.id, t));
                setState(() => _rev++);
              }),
            ]),
          ),
        ),
      ]),
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  int _rev = 0;
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('الإشعارات')),
      body: AsyncBody<List<AppNotification>>(
        key: ValueKey(_rev),
        future: s.repo.notifications(s.user!),
        builder: (c, list) => list.isEmpty
            ? const EmptyState(icon: Icons.notifications_off_outlined, text: 'لا توجد إشعارات')
            : ListView(padding: const EdgeInsets.all(12), children: [
                for (final n in list)
                  Card(
                    child: ListTile(
                      leading: Icon(n.read ? Icons.notifications_none : Icons.notifications_active, color: n.read ? MQ.muted : MQ.primary),
                      title: Text(n.title, style: TextStyle(fontWeight: n.read ? FontWeight.w500 : FontWeight.w800)),
                      subtitle: Text('${n.body}\n${fmtDate(n.createdAt)}'),
                      isThreeLine: true,
                      onTap: () async { await s.repo.markNotificationRead(s.user!, n.id); setState(() => _rev++); },
                    ),
                  ),
              ]),
      ),
    );
  }
}

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final u = s.user!;
    final name = TextEditingController(text: u.name);
    final email = TextEditingController(text: u.email);
    return ListView(padding: const EdgeInsets.all(16), children: [
      const CircleAvatar(radius: 40, child: Icon(Icons.person, size: 40)),
      const SizedBox(height: 8),
      Center(child: Chip(label: Text(roleLabel(u.role)))),
      const SizedBox(height: 12),
      TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم')),
      const SizedBox(height: 10),
      TextField(controller: email, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'البريد')),
      const SizedBox(height: 10),
      TextField(controller: TextEditingController(text: u.username), readOnly: true, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'اسم المستخدم')),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: () async {
          await guarded(context, () async { final nu = await s.repo.updateProfile(u, name: name.text, email: email.text); s.updateUser(nu); }, ok: 'تم الحفظ');
        },
        child: const Text('حفظ'),
      ),
    ]);
  }
}

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final u = s.user!;
    return ListView(padding: const EdgeInsets.all(12), children: [
      Card(child: SwitchListTile(title: const Text('الوضع الداكن'), value: s.themeMode == ThemeMode.dark, onChanged: (v) => s.setTheme(v ? ThemeMode.dark : ThemeMode.light))),
      if (s.isDemo)
        Card(child: ListTile(leading: const Icon(Icons.fact_check_outlined, color: MQ.primary), title: const Text('حالة الميزات: ما يعمل وما لم يُنفَّذ'), trailing: const Icon(Icons.chevron_left), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FeatureStatusScreen())))),
      Card(child: ListTile(leading: const Icon(Icons.shield_outlined, color: MQ.primary), title: const Text('حماية المحتوى'), subtitle: const Text('الفيديوهات والبث محميّة بـ FLAG_SECURE مع رصد التسجيل/الشاشات الخارجية حيثما يدعمه أندرويد. لا توجد حماية مطلقة.'))),
      if (s.isDemo && u.isStudent)
        Card(
          child: ListTile(
            leading: const Icon(Icons.devices_other, color: MQ.warning),
            title: const Text('محاكاة دخول من جهاز آخر (تجريبي)'),
            subtitle: const Text('يطبّق جلسة الجهاز الواحد: سيُطرد هذا الجهاز خلال ~10 ثوانٍ.'),
            onTap: () {
              (s.repo as DemoRepository).demoSimulateOtherDeviceLogin(u.id);
              showMsg(context, 'تمت المحاكاة — انتظر الطرد');
            },
          ),
        ),
      Card(child: ListTile(leading: const Icon(Icons.logout, color: MQ.danger), title: const Text('تسجيل الخروج'), onTap: () => s.logout())),
    ]);
  }
}


/// شفافية كاملة: ما يعمل فعلاً في الوضع التجريبي، وما هو شاشة تجريبية، وما يحتاج الـ API.
class FeatureStatusScreen extends StatelessWidget {
  const FeatureStatusScreen({super.key});

  static const _working = [
    'تسجيل الدخول، إنشاء حساب (طلب يوافق عليه الأدمن)، تصفّح الكتالوج كضيف',
    'الأدوار الثلاثة وصلاحياتها (مفروضة في طبقة البيانات)',
    'الكورسات والمسارات والمحاضرات وإكمال الدرس',
    'الاختبارات: اختيار متعدد + مقالي، عدّاد، تسليم تلقائي، تصحيح يدوي',
    'إدارة الكورسات/المسارات/الدروس/الاختبارات/المدرّسين/الطلاب/طلبات التسجيل',
    'دردشة نصية، إشعارات، وضع داكن، ملف شخصي، جلسة الجهاز الواحد',
    'تشغيل الفيديو التجريبي المحلي مع حماية FLAG_SECURE والرصد (يحتاج اختباراً على جهاز حقيقي)',
  ];
  static const _placeholder = [
    'فتح PDF/صورة/ملف: شاشة تجريبية بلا ملف فعلي',
    'إضافة درس: يُستخدم فيديو تجريبي بدل رفع ملف',
    'البث المباشر: فيديو تجريبي بدل بث HLS حقيقي',
  ];
  static const _needsApi = [
    'حفظ البيانات بشكل دائم (البيانات الآن في الذاكرة وتعود لأصلها عند إعادة التشغيل)',
    'رفع الملفات (فيديو/أغلفة/صور الملف الشخصي/مرفقات الدردشة)',
    'كلمات المرور الحقيقية والجلسات (الآن بيانات DEMO فقط)',
    'الروابط الموقّعة لملفات المحاضرات، الموعد النهائي للاختبار من الخادم',
    'تحديث الدردشة والإشعارات اللحظي (Polling) والإشعارات الدفعية',
    'الحفاظ على الجلسة بعد إغلاق التطبيق',
  ];

  Widget _group(String title, Color c, IconData icon, List<String> items) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Icon(icon, color: c), const SizedBox(width: 8), Expanded(child: Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: c)))]),
            const SizedBox(height: 8),
            for (final i in items) Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text('• $i')),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('حالة الميزات')),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          _group('يعمل الآن في الوضع التجريبي', MQ.success, Icons.check_circle, _working),
          _group('شاشات تجريبية (placeholder)', MQ.warning, Icons.science_outlined, _placeholder),
          _group('غير منفّذ — يتطلب ربط PHP API', MQ.danger, Icons.cloud_off, _needsApi),
        ]),
      );
}
