import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

/// إدارة الكورسات — أدمن فقط (المدرّس لا يرى هذه الشاشة، والمستودع يرفض أيضاً).
class ManageCoursesView extends StatefulWidget {
  const ManageCoursesView({super.key});
  @override
  State<ManageCoursesView> createState() => _ManageCoursesViewState();
}

class _ManageCoursesViewState extends State<ManageCoursesView> {
  int _rev = 0;
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _edit(context, s, null), icon: const Icon(Icons.add), label: const Text('كورس جديد')),
      body: AsyncBody<List<Course>>(
        key: ValueKey(_rev),
        future: s.repo.catalog(),
        builder: (c, list) => ListView(padding: const EdgeInsets.all(12), children: [
          for (final co in list)
            Card(
              child: ListTile(
                title: Text(co.title),
                subtitle: Text('${co.category} • ${co.instructor}'),
                onTap: () => _edit(context, s, co),
                trailing: IconButton(icon: const Icon(Icons.delete_outline, color: MQ.danger), onPressed: () async {
                  if (!await confirm(context, 'حذف الكورس وكل محتواه؟')) return;
                  await guarded(context, () => s.repo.deleteCourse(s.user!, co.id), ok: 'تم الحذف');
                  setState(() => _rev++);
                }),
              ),
            ),
        ]),
      ),
    );
  }

  Future<void> _edit(BuildContext context, AppState s, Course? co) async {
    final title = TextEditingController(text: co?.title ?? '');
    final cat = TextEditingController(text: co?.category ?? 'عام');
    final inst = TextEditingController(text: co?.instructor ?? '');
    final dur = TextEditingController(text: co?.duration ?? '');
    final desc = TextEditingController(text: co?.description ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(co == null ? 'كورس جديد' : 'تعديل الكورس'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: title, decoration: const InputDecoration(labelText: 'العنوان')),
            const SizedBox(height: 8),
            TextField(controller: cat, decoration: const InputDecoration(labelText: 'التصنيف')),
            const SizedBox(height: 8),
            TextField(controller: inst, decoration: const InputDecoration(labelText: 'المدرّس')),
            const SizedBox(height: 8),
            TextField(controller: dur, decoration: const InputDecoration(labelText: 'المدة')),
            const SizedBox(height: 8),
            TextField(controller: desc, maxLines: 3, decoration: const InputDecoration(labelText: 'الوصف')),
          ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ'))],
      ),
    );
    if (ok != true || title.text.trim().isEmpty) return;
    await guarded(
      context,
      () => s.repo.saveCourse(s.user!, Course(id: co?.id ?? '', title: title.text.trim(), category: cat.text, instructor: inst.text, duration: dur.text, description: desc.text, pathId: co?.pathId, colorIndex: co?.colorIndex ?? 0)),
      ok: 'تم الحفظ',
    );
    setState(() => _rev++);
  }
}

class ManagePathsView extends StatefulWidget {
  const ManagePathsView({super.key});
  @override
  State<ManagePathsView> createState() => _ManagePathsViewState();
}

class _ManagePathsViewState extends State<ManagePathsView> {
  int _rev = 0;
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _edit(context, s, null), icon: const Icon(Icons.add), label: const Text('مسار جديد')),
      body: AsyncBody<List<LearningPath>>(
        key: ValueKey(_rev),
        future: s.repo.paths(s.user!),
        builder: (c, list) => ListView(padding: const EdgeInsets.all(12), children: [
          for (final p in list)
            Card(
              child: ListTile(
                title: Text(p.title),
                subtitle: Text(p.description),
                onTap: () => _edit(context, s, p),
                trailing: IconButton(icon: const Icon(Icons.delete_outline, color: MQ.danger), onPressed: () async {
                  if (!await confirm(context, 'حذف المسار؟')) return;
                  await guarded(context, () => s.repo.deletePath(s.user!, p.id), ok: 'تم الحذف');
                  setState(() => _rev++);
                }),
              ),
            ),
        ]),
      ),
    );
  }

  Future<void> _edit(BuildContext context, AppState s, LearningPath? p) async {
    final t = await promptText(context, p == null ? 'مسار جديد' : 'تعديل المسار', hint: 'عنوان المسار', initial: p?.title ?? '');
    if (t == null || t.trim().isEmpty) return;
    await guarded(context, () => s.repo.savePath(s.user!, LearningPath(id: p?.id ?? '', title: t.trim(), description: p?.description ?? '')), ok: 'تم الحفظ');
    setState(() => _rev++);
  }
}

/// الطلاب: الأدمن يضيف ويسجّل؛ المدرّس عرض فقط (لا أزرار تعديل، والمستودع يرفض أيضاً).
class StudentsView extends StatefulWidget {
  const StudentsView({super.key});
  @override
  State<StudentsView> createState() => _StudentsViewState();
}

class _StudentsViewState extends State<StudentsView> {
  int _rev = 0;
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final u = s.user!;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: u.isAdmin ? FloatingActionButton.extended(onPressed: () => _add(context, s), icon: const Icon(Icons.person_add), label: const Text('إضافة طالب')) : null,
      body: AsyncBody<List<AppUser>>(
        key: ValueKey(_rev),
        future: s.repo.students(u),
        builder: (c, list) => Column(children: [
          if (u.isTeacher)
            Container(width: double.infinity, color: MQ.primarySoft, padding: const EdgeInsets.all(10), child: const Text('عرض فقط: طلاب كورساتك المُسنَدة.', style: TextStyle(color: MQ.text))),
          Expanded(
            child: list.isEmpty
                ? const EmptyState(icon: Icons.school_outlined, text: 'لا يوجد طلاب')
                : ListView(padding: const EdgeInsets.all(12), children: [
                    for (final st in list)
                      Card(
                        child: ListTile(
                          leading: const CircleAvatar(child: Icon(Icons.person)),
                          title: Text(st.name),
                          subtitle: Text('@${st.username}'),
                          onTap: () => _access(context, s, st),
                        ),
                      ),
                  ]),
          ),
        ]),
      ),
    );
  }

  Future<void> _access(BuildContext context, AppState s, AppUser st) async {
    final u = s.user!;
    final courses = await s.repo.catalog();
    final enrolled = await s.repo.enrolledCourseIds(u, st.id);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text('كورسات ${st.name}'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final co in courses.where((c) => u.isAdmin || enrolled.contains(c.id)))
                CheckboxListTile(
                  title: Text(co.title),
                  value: enrolled.contains(co.id),
                  // المدرّس: لا يستطيع تغيير التسجيل (onChanged = null)
                  onChanged: u.isAdmin
                      ? (v) async {
                          final ok = await guarded(context, () => s.repo.setEnrollment(u, st.id, co.id, v == true));
                          if (ok) set(() { v == true ? enrolled.add(co.id) : enrolled.remove(co.id); });
                        }
                      : null,
                ),
            ]),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق'))],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, AppState s) async {
    final n = TextEditingController();
    final un = TextEditingController();
    final pw = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إضافة طالب'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: n, decoration: const InputDecoration(labelText: 'الاسم')),
          const SizedBox(height: 8),
          TextField(controller: un, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'اسم المستخدم')),
          const SizedBox(height: 8),
          TextField(controller: pw, obscureText: true, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'كلمة المرور')),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إضافة'))],
      ),
    );
    if (ok != true) return;
    await guarded(context, () => s.repo.createStudent(s.user!, name: n.text, username: un.text, password: pw.text), ok: 'تمت الإضافة');
    setState(() => _rev++);
  }
}

class ManageTeachersView extends StatefulWidget {
  const ManageTeachersView({super.key});
  @override
  State<ManageTeachersView> createState() => _ManageTeachersViewState();
}

class _ManageTeachersViewState extends State<ManageTeachersView> {
  int _rev = 0;
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _add(context, s), icon: const Icon(Icons.person_add), label: const Text('مدرّس جديد')),
      body: AsyncBody<List<AppUser>>(
        key: ValueKey(_rev),
        future: s.repo.teachers(s.user!),
        builder: (c, list) => list.isEmpty
            ? const EmptyState(icon: Icons.co_present, text: 'لا يوجد مدرّسون')
            : ListView(padding: const EdgeInsets.all(12), children: [
                for (final t in list)
                  Card(child: ListTile(leading: const CircleAvatar(child: Icon(Icons.co_present)), title: Text(t.name), subtitle: Text('@${t.username} — اضغط لإسناد الكورسات'), onTap: () => _assign(context, s, t))),
              ]),
      ),
    );
  }

  Future<void> _assign(BuildContext context, AppState s, AppUser t) async {
    final courses = await s.repo.catalog();
    final assigned = await s.repo.teacherCourseIds(s.user!, t.id);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text('كورسات ${t.name}'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final co in courses)
                CheckboxListTile(
                  title: Text(co.title),
                  value: assigned.contains(co.id),
                  onChanged: (v) async {
                    final ok = await guarded(context, () => s.repo.setTeacherCourse(s.user!, t.id, co.id, v == true));
                    if (ok) set(() { v == true ? assigned.add(co.id) : assigned.remove(co.id); });
                  },
                ),
            ]),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق'))],
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, AppState s) async {
    final n = TextEditingController();
    final un = TextEditingController();
    final pw = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('مدرّس جديد'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: n, decoration: const InputDecoration(labelText: 'الاسم')),
          const SizedBox(height: 8),
          TextField(controller: un, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'اسم المستخدم')),
          const SizedBox(height: 8),
          TextField(controller: pw, obscureText: true, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'كلمة المرور')),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إضافة'))],
      ),
    );
    if (ok != true) return;
    await guarded(context, () => s.repo.createTeacher(s.user!, name: n.text, username: un.text, password: pw.text), ok: 'تمت الإضافة');
    setState(() => _rev++);
  }
}

class RegistrationRequestsView extends StatefulWidget {
  const RegistrationRequestsView({super.key});
  @override
  State<RegistrationRequestsView> createState() => _RegistrationRequestsViewState();
}

class _RegistrationRequestsViewState extends State<RegistrationRequestsView> {
  int _rev = 0;
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return AsyncBody<List<RegistrationRequest>>(
      key: ValueKey(_rev),
      future: s.repo.registrationRequests(s.user!),
      builder: (c, list) => list.isEmpty
          ? const EmptyState(icon: Icons.person_add_disabled, text: 'لا توجد طلبات')
          : ListView(padding: const EdgeInsets.all(12), children: [
              for (final r in list)
                Card(
                  child: ListTile(
                    title: Text(r.name),
                    subtitle: Text('@${r.username} • ${roleLabel(r.requestedRole)} • ${fmtDate(r.createdAt)}'),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(icon: const Icon(Icons.check_circle, color: MQ.success), onPressed: () async { await guarded(context, () => s.repo.resolveRegistration(s.user!, r.id, true), ok: 'تمت الموافقة'); setState(() => _rev++); }),
                      IconButton(icon: const Icon(Icons.cancel, color: MQ.danger), onPressed: () async { await guarded(context, () => s.repo.resolveRegistration(s.user!, r.id, false), ok: 'تم الرفض'); setState(() => _rev++); }),
                    ]),
                  ),
                ),
            ]),
    );
  }
}
