import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    setState(() { _busy = true; _error = null; });
    final err = await context.read<AppState>().login(_user.text, _pass.text);
    if (mounted) setState(() { _busy = false; _error = err; });
  }

  void _fill(String u, String p) { _user.text = u; _pass.text = p; }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          if (s.isDemo) const DemoBanner(),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Image.asset('assets/images/logo.png', height: 88),
                    const SizedBox(height: 12),
                    const Text('مَقْلَمَة', textAlign: TextAlign.center, style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: MQ.primary)),
                    const Text('منصة تعليمية لإدارة الكورسات والدروس والطلاب', textAlign: TextAlign.center, style: TextStyle(color: MQ.muted)),
                    const SizedBox(height: 24),
                    if (s.notice != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: MQ.warning.withAlpha(40), borderRadius: BorderRadius.circular(10)),
                        child: Text(s.notice!),
                      ),
                    TextField(controller: _user, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'اسم المستخدم أو البريد', prefixIcon: Icon(Icons.person_outline))),
                    const SizedBox(height: 12),
                    TextField(controller: _pass, obscureText: true, textDirection: TextDirection.ltr, onSubmitted: (_) => _submit(), decoration: const InputDecoration(labelText: 'كلمة المرور', prefixIcon: Icon(Icons.lock_outline))),
                    if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: MQ.danger))),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: _busy ? null : _submit, child: _busy ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('تسجيل الدخول')),
                    const SizedBox(height: 8),
                    OutlinedButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())), child: const Text('إنشاء حساب جديد')),
                    TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GuestCatalogScreen())), child: const Text('تصفّح الكورسات بدون تسجيل')),
                    if (s.isDemo) ...[
                      const Divider(height: 32),
                      const Text('حسابات تجريبية (DEMO) — اضغط للتعبئة:', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        ActionChip(label: const Text('أدمن'), onPressed: () => _fill('demo_admin', 'Admin@demo1')),
                        ActionChip(label: const Text('مدرّس'), onPressed: () => _fill('demo_teacher', 'Teacher@demo1')),
                        ActionChip(label: const Text('طالب'), onPressed: () => _fill('demo_student', 'Student@demo1')),
                        ActionChip(label: const Text('طالبة (مسار)'), onPressed: () => _fill('demo_student2', 'Student@demo1')),
                      ]),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _user = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _pass = TextEditingController();
  UserRole _role = UserRole.student;

  @override
  Widget build(BuildContext context) {
    final repo = context.read<AppState>().repo;
    return Scaffold(
      appBar: AppBar(title: const Text('إنشاء حساب')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        const Text('سيُرسل طلبك للأدمن للمراجعة والموافقة.', style: TextStyle(color: MQ.muted)),
        const SizedBox(height: 12),
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'الاسم الكامل')),
        const SizedBox(height: 10),
        TextField(controller: _user, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'اسم المستخدم (إنجليزي)')),
        const SizedBox(height: 10),
        TextField(controller: _email, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'البريد (اختياري)')),
        const SizedBox(height: 10),
        TextField(controller: _phone, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'الهاتف (اختياري)')),
        const SizedBox(height: 10),
        TextField(controller: _pass, obscureText: true, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'كلمة المرور (6 أحرف فأكثر)')),
        const SizedBox(height: 10),
        SegmentedButton<UserRole>(
          segments: const [ButtonSegment(value: UserRole.student, label: Text('طالب')), ButtonSegment(value: UserRole.teacher, label: Text('مدرّس'))],
          selected: {_role},
          onSelectionChanged: (v) => setState(() => _role = v.first),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () async {
            final ok = await guarded(context, () => repo.submitRegistration(name: _name.text, username: _user.text, email: _email.text, phone: _phone.text, password: _pass.text, role: _role), ok: 'تم إرسال طلبك للأدمن');
            if (ok && context.mounted) Navigator.pop(context);
          },
          child: const Text('إرسال الطلب'),
        ),
      ]),
    );
  }
}

class GuestCatalogScreen extends StatelessWidget {
  const GuestCatalogScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final repo = context.read<AppState>().repo;
    return Scaffold(
      appBar: AppBar(title: const Text('الكورسات المتاحة')),
      body: AsyncBody<List<Course>>(
        future: repo.catalog(),
        builder: (c, courses) => ListView(padding: const EdgeInsets.all(12), children: [
          for (final co in courses)
            Card(clipBehavior: Clip.antiAlias, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CourseCover(course: co),
              ListTile(title: Text(co.title), subtitle: Text('${co.category} • ${co.instructor}\n${co.description}'), isThreeLine: true),
            ])),
          const Padding(padding: EdgeInsets.all(12), child: Text('للاشتراك سجّل حساباً وسيقوم الأدمن بتسجيلك في الكورس.', textAlign: TextAlign.center, style: TextStyle(color: MQ.muted))),
        ]),
      ),
    );
  }
}
