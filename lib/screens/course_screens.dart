import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import 'protected_video_screen.dart';
import 'quiz_screens.dart';
import 'social_screens.dart';

class DashboardView extends StatelessWidget {
  final VoidCallback onOpenCourses;
  const DashboardView({super.key, required this.onOpenCourses});
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final u = s.user!;
    final repo = s.repo;
    return AsyncBody<List<dynamic>>(
      future: Future.wait<dynamic>([
        repo.myCourses(u),
        u.isStaff ? repo.students(u) : Future.value(<AppUser>[]),
        repo.quizzes(u),
        repo.paths(u),
      ]),
      builder: (c, d) {
        final courses = d[0] as List<Course>;
        final students = d[1] as List<AppUser>;
        final quizzes = d[2] as List<Quiz>;
        final paths = d[3] as List<LearningPath>;
        Widget stat(IconData i, String v, String l) => Expanded(
              child: Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(children: [Icon(i, color: MQ.primary), Text(v, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)), Text(l, style: const TextStyle(color: MQ.muted, fontSize: 12))]))),
            );
        return ListView(padding: const EdgeInsets.all(14), children: [
          Text('أهلاً، ${u.name}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
          const Text('هذه نظرة سريعة على نشاطك في المنصة.', style: TextStyle(color: MQ.muted)),
          const SizedBox(height: 12),
          Row(children: [
            stat(Icons.book, '${courses.length}', 'الكورسات'),
            if (u.isStaff) stat(Icons.school, '${students.length}', 'الطلاب'),
            stat(Icons.quiz, '${quizzes.length}', 'الاختبارات'),
            if (!u.isTeacher) stat(Icons.route, '${paths.length}', 'المسارات'),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Text(u.isAdmin ? 'أحدث الكورسات' : 'كورساتي', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const Spacer(),
            TextButton(onPressed: onOpenCourses, child: const Text('عرض الكل')),
          ]),
          if (courses.isEmpty) const EmptyState(icon: Icons.info_outline, text: 'لا توجد كورسات بعد'),
          for (final co in courses.take(6)) CourseTile(course: co),
        ]);
      },
    );
  }
}

class CourseTile extends StatelessWidget {
  final Course course;
  final bool locked;
  const CourseTile({super.key, required this.course, this.locked = false});
  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CourseCover(course: course),
            ListTile(
              title: Text(course.title, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('${course.category} • ${course.instructor} • ${course.duration}'),
              trailing: locked ? const Icon(Icons.lock, color: MQ.muted) : const Icon(Icons.chevron_left),
            ),
          ]),
        ),
      );
}

/// الكورسات: الطالب يرى الكتالوج كله، المفتوح له فقط يُفتح (الباقي مقفل).
class CoursesView extends StatelessWidget {
  const CoursesView({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final u = s.user!;
    return AsyncBody<List<dynamic>>(
      future: Future.wait<dynamic>([u.isStudent ? s.repo.catalog() : s.repo.myCourses(u), s.repo.myCourses(u)]),
      builder: (c, d) {
        final all = d[0] as List<Course>;
        final mine = (d[1] as List<Course>).map((e) => e.id).toSet();
        if (all.isEmpty) return const EmptyState(icon: Icons.menu_book, text: 'لا توجد كورسات');
        return ListView(padding: const EdgeInsets.all(14), children: [for (final co in all) CourseTile(course: co, locked: u.isStudent && !mine.contains(co.id))]);
      },
    );
  }
}

class CourseDetailScreen extends StatefulWidget {
  final Course course;
  const CourseDetailScreen({super.key, required this.course});
  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  int _rev = 0;
  void _reload() => setState(() => _rev++);

  IconData _icon(LessonType t) {
    switch (t) {
      case LessonType.video: return Icons.play_circle_outline;
      case LessonType.record: return Icons.movie_outlined;
      case LessonType.pdf: return Icons.picture_as_pdf_outlined;
      case LessonType.image: return Icons.image_outlined;
      case LessonType.file: return Icons.attach_file;
    }
  }

  void _open(Lesson l) {
    final protect = AppConfig.protectedLessonTypes.contains(l.type.name);
    Navigator.push(context, MaterialPageRoute(builder: (_) => protect ? ProtectedVideoScreen(lesson: l) : LessonFileScreen(lesson: l)));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final u = s.user!;
    final co = widget.course;
    return Scaffold(
      appBar: AppBar(title: Text(co.title)),
      floatingActionButton: u.isStaff
          ? FloatingActionButton.extended(onPressed: () => _addLesson(context, s), icon: const Icon(Icons.add), label: const Text('إضافة درس'))
          : null,
      body: AsyncBody<List<dynamic>>(
        key: ValueKey(_rev),
        future: Future.wait<dynamic>([s.repo.hasCourseAccess(u, co), s.repo.lessons(u, co.id), s.repo.quizzes(u), s.repo.completedLessons(u)]),
        builder: (c, d) {
          final access = d[0] as bool;
          final lessons = d[1] as List<Lesson>;
          final quizzes = (d[2] as List<Quiz>).where((q) => q.courseId == co.id).toList();
          final done = d[3] as Set<String>;
          return ListView(padding: const EdgeInsets.all(14), children: [
            CourseCover(course: co, height: 120),
            const SizedBox(height: 10),
            Text(co.description),
            const SizedBox(height: 12),
            if (!access && !u.isAdmin)
              Card(color: MQ.warning.withAlpha(40), child: const Padding(padding: EdgeInsets.all(14), child: Row(children: [Icon(Icons.lock), SizedBox(width: 10), Expanded(child: Text('هذا الكورس غير متاح لك بعد. تواصل مع إدارة المنصة لتسجيلك.'))]))),
            if (access || u.isAdmin) ...[
              const Text('المحاضرات', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              if (lessons.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('لا توجد محاضرات بعد', style: TextStyle(color: MQ.muted))),
              for (final l in lessons)
                Card(
                  child: ListTile(
                    leading: Icon(_icon(l.type), color: MQ.primary),
                    title: Text(l.title),
                    subtitle: Text(l.duration),
                    onTap: () => _open(l),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (u.isStudent && l.type == LessonType.video)
                        IconButton(
                          tooltip: 'تم الإكمال',
                          icon: Icon(done.contains(l.id) ? Icons.check_circle : Icons.check_circle_outline, color: done.contains(l.id) ? MQ.success : MQ.muted),
                          onPressed: () async { await guarded(context, () => s.repo.setLessonCompleted(u, l.id, !done.contains(l.id))); _reload(); },
                        ),
                      if (u.isStaff)
                        IconButton(icon: const Icon(Icons.delete_outline, color: MQ.danger), onPressed: () async {
                          if (!await confirm(context, 'حذف الدرس؟')) return;
                          await guarded(context, () => s.repo.deleteLesson(u, l.id), ok: 'تم الحذف');
                          _reload();
                        }),
                    ]),
                  ),
                ),
              const SizedBox(height: 12),
              const Text('الاختبارات', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              if (quizzes.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('لا توجد اختبارات', style: TextStyle(color: MQ.muted))),
              for (final q in quizzes)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.quiz_outlined, color: MQ.accent),
                    title: Text(q.title),
                    subtitle: Text('${q.durationMinutes} دقيقة'),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => u.isStudent ? QuizEntryScreen(quiz: q) : QuizResultsScreen(quiz: q))).then((_) => _reload()),
                  ),
                ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoomScreen(course: co))),
                icon: const Icon(Icons.forum_outlined),
                label: const Text('دردشة الكورس'),
              ),
            ],
          ]);
        },
      ),
    );
  }

  Future<void> _addLesson(BuildContext context, AppState s) async {
    final title = TextEditingController();
    var type = LessonType.video;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('إضافة درس'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: title, decoration: const InputDecoration(labelText: 'عنوان الدرس')),
            const SizedBox(height: 10),
            DropdownButtonFormField<LessonType>(
              value: type,
              items: const [
                DropdownMenuItem(value: LessonType.video, child: Text('فيديو')),
                DropdownMenuItem(value: LessonType.record, child: Text('ريكورد')),
                DropdownMenuItem(value: LessonType.pdf, child: Text('PDF')),
                DropdownMenuItem(value: LessonType.image, child: Text('صورة')),
                DropdownMenuItem(value: LessonType.file, child: Text('ملف')),
              ],
              onChanged: (v) => set(() => type = v ?? type),
            ),
            const SizedBox(height: 8),
            const Text('رفع الملفات الفعلي يُفعَّل عند ربط الـ API (api/upload_lesson.php). في الوضع التجريبي يُستخدم فيديو تجريبي.', style: TextStyle(fontSize: 12, color: MQ.muted)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('إضافة')),
          ],
        ),
      ),
    );
    if (ok != true || title.text.trim().isEmpty) return;
    await guarded(context, () => s.repo.addLesson(s.user!, Lesson(id: '', courseId: widget.course.id, title: title.text.trim(), type: type)), ok: 'تمت الإضافة');
    _reload();
  }
}

/// عرض ملفات غير محمية (PDF/صورة/ملف) — نسخة تجريبية بدون ملفات فعلية.
class LessonFileScreen extends StatelessWidget {
  final Lesson lesson;
  const LessonFileScreen({super.key, required this.lesson});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(lesson.title)),
        body: const EmptyState(icon: Icons.insert_drive_file_outlined, text: 'ملف تجريبي (DEMO): لا يوجد ملف فعلي. يُعرض هنا PDF/الصورة عند ربط الـ API.'),
      );
}

class PathsView extends StatelessWidget {
  const PathsView({super.key});
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return AsyncBody<List<dynamic>>(
      future: Future.wait<dynamic>([s.repo.paths(s.user!), s.repo.catalog()]),
      builder: (c, d) {
        final paths = d[0] as List<LearningPath>;
        final courses = d[1] as List<Course>;
        if (paths.isEmpty) return const EmptyState(icon: Icons.route, text: 'لا توجد مسارات');
        return ListView(padding: const EdgeInsets.all(14), children: [
          for (final p in paths)
            Card(
              child: ExpansionTile(
                leading: const Icon(Icons.route, color: MQ.primary),
                title: Text(p.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(p.description),
                children: [for (final co in courses.where((x) => x.pathId == p.id)) ListTile(title: Text(co.title), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CourseDetailScreen(course: co))))],
              ),
            ),
        ]);
      },
    );
  }
}
