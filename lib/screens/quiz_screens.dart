import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';

String gradingLabel(QuizAttempt a) {
  if (a.grading == GradingStatus.pending) return 'بانتظار تصحيح الأسئلة المقالية';
  return 'النتيجة: ${a.score}/${a.maxScore} (${a.maxScore == 0 ? 0 : (a.score * 100 / a.maxScore).round()}%)';
}

/// الطالب: يرى نتيجته إن أدّى الاختبار، وإلا زر البدء.
class QuizEntryScreen extends StatelessWidget {
  final Quiz quiz;
  const QuizEntryScreen({super.key, required this.quiz});
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text(quiz.title)),
      body: AsyncBody<List<QuizAttempt>>(
        future: s.repo.myAttempts(s.user!),
        builder: (c, attempts) {
          final mine = attempts.where((a) => a.quizId == quiz.id).toList();
          if (mine.isNotEmpty) return QuizResultBody(quiz: quiz, attempt: mine.first);
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.timer_outlined, size: 56, color: MQ.primary),
                Text(quiz.description),
                const SizedBox(height: 8),
                Text('المدة: ${quiz.durationMinutes} دقيقة — محاولة واحدة فقط', style: const TextStyle(color: MQ.muted)),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => QuizTakeScreen(quiz: quiz))),
                  child: const Text('ابدأ الاختبار'),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }
}

class QuizTakeScreen extends StatefulWidget {
  final Quiz quiz;
  const QuizTakeScreen({super.key, required this.quiz});
  @override
  State<QuizTakeScreen> createState() => _QuizTakeScreenState();
}

class _QuizTakeScreenState extends State<QuizTakeScreen> {
  late int _left = widget.quiz.durationMinutes * 60;
  Timer? _timer;
  final Map<String, String> _answers = {};
  List<QuizQuestion> _qs = [];
  bool _loading = true;
  bool _submitted = false;

  @override
  void initState() {
    super.initState();
    final s = context.read<AppState>();
    s.repo.questions(s.user!, widget.quiz.id).then((q) {
      if (!mounted) return;
      setState(() { _qs = q; _loading = false; });
      _timer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (_left <= 1) { t.cancel(); _submit(auto: true); return; }
        setState(() => _left--);
      });
    });
  }

  Future<void> _submit({bool auto = false}) async {
    if (_submitted) return;
    _submitted = true;
    _timer?.cancel();
    final s = context.read<AppState>();
    QuizAttempt? a;
    final ok = await guarded(context, () async => a = await s.repo.submitQuiz(s.user!, widget.quiz.id, _answers));
    if (!mounted) return;
    if (ok && a != null) {
      showMsg(context, auto ? 'انتهى الوقت — تم التسليم' : 'تم التسليم');
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: Text(widget.quiz.title)), body: QuizResultBody(quiz: widget.quiz, attempt: a!))));
    } else {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mm = (_left ~/ 60).toString().padLeft(2, '0');
    final ss = (_left % 60).toString().padLeft(2, '0');
    return Scaffold(
      appBar: AppBar(title: Text(widget.quiz.title), actions: [Center(child: Padding(padding: const EdgeInsets.all(12), child: Text('$mm:$ss', style: TextStyle(fontWeight: FontWeight.w900, color: _left < 60 ? MQ.danger : MQ.primary))))]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(14), children: [
              for (var i = 0; i < _qs.length; i++) _question(i, _qs[i]),
              const SizedBox(height: 12),
              FilledButton(onPressed: () => _submit(), child: const Text('تسليم الاختبار')),
            ]),
    );
  }

  Widget _question(int i, QuizQuestion q) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${i + 1}. ${q.text}  (${q.points} درجة)', style: const TextStyle(fontWeight: FontWeight.w700)),
            if (q.type == QuestionType.essay)
              TextField(maxLines: 4, onChanged: (v) => _answers[q.id] = v, decoration: const InputDecoration(hintText: 'اكتب إجابتك (تصحيح يدوي)'))
            else
              Column(children: [
                for (var k = 0; k < q.options.length; k++)
                  RadioListTile<String>(
                    value: '$k',
                    groupValue: _answers[q.id],
                    onChanged: (v) => setState(() => _answers[q.id] = v ?? ''),
                    title: Text(q.options[k]),
                    dense: true,
                  ),
              ]),
          ]),
        ),
      );
}

class QuizResultBody extends StatelessWidget {
  final Quiz quiz;
  final QuizAttempt attempt;
  const QuizResultBody({super.key, required this.quiz, required this.attempt});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
        const Icon(Icons.verified_outlined, size: 56, color: MQ.success),
        const SizedBox(height: 8),
        Text(gradingLabel(attempt), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('تاريخ التسليم: ${fmtDate(attempt.submittedAt)}', textAlign: TextAlign.center, style: const TextStyle(color: MQ.muted)),
      ]);
}

/// المدرّس/الأدمن: نتائج الاختبار وتصحيح المقالي (نطاق المدرّس يُفرض في المستودع).
class QuizResultsScreen extends StatefulWidget {
  final Quiz quiz;
  const QuizResultsScreen({super.key, required this.quiz});
  @override
  State<QuizResultsScreen> createState() => _QuizResultsScreenState();
}

class _QuizResultsScreenState extends State<QuizResultsScreen> {
  int _rev = 0;
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text('نتائج: ${widget.quiz.title}')),
      body: AsyncBody<List<dynamic>>(
        key: ValueKey(_rev),
        future: Future.wait<dynamic>([s.repo.attemptsForQuiz(s.user!, widget.quiz.id), s.repo.students(s.user!), s.repo.questions(s.user!, widget.quiz.id)]),
        builder: (c, d) {
          final attempts = d[0] as List<QuizAttempt>;
          final students = d[1] as List<AppUser>;
          final qs = d[2] as List<QuizQuestion>;
          if (attempts.isEmpty) return const EmptyState(icon: Icons.inbox_outlined, text: 'لا توجد محاولات بعد');
          String nameOf(String id) => students.where((x) => x.id == id).map((x) => x.name).firstOrNull ?? id;
          return ListView(padding: const EdgeInsets.all(12), children: [
            for (final a in attempts)
              Card(
                child: ListTile(
                  title: Text(nameOf(a.userId)),
                  subtitle: Text(gradingLabel(a)),
                  trailing: qs.any((q) => q.type == QuestionType.essay) ? const Icon(Icons.rate_review_outlined) : null,
                  onTap: qs.any((q) => q.type == QuestionType.essay) ? () => _grade(context, s, a, qs) : null,
                ),
              ),
          ]);
        },
      ),
    );
  }

  Future<void> _grade(BuildContext context, AppState s, QuizAttempt a, List<QuizQuestion> qs) async {
    final essays = qs.where((q) => q.type == QuestionType.essay).toList();
    final ctrls = {for (final q in essays) q.id: TextEditingController(text: a.essayGrades[q.id]?.toString() ?? '')};
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تصحيح الأسئلة المقالية'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final q in essays) ...[
              Text(q.text, style: const TextStyle(fontWeight: FontWeight.w700)),
              Container(width: double.infinity, margin: const EdgeInsets.symmetric(vertical: 6), padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: MQ.primarySoft, borderRadius: BorderRadius.circular(8)), child: Text(a.answers[q.id] ?? '(لا توجد إجابة)', style: const TextStyle(color: MQ.text))),
              TextField(controller: ctrls[q.id], keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'الدرجة (من ${q.points})')),
              const SizedBox(height: 10),
            ],
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok != true) return;
    final grades = <String, int>{for (final e in ctrls.entries) if (int.tryParse(e.value.text) != null) e.key: int.parse(e.value.text)};
    await guarded(context, () => s.repo.gradeEssays(s.user!, a.id, grades), ok: 'تم حفظ الدرجات');
    setState(() => _rev++);
  }
}

/// إدارة الاختبارات (أدمن: الكل — مدرّس: كورساته فقط).
class ManageQuizzesView extends StatefulWidget {
  const ManageQuizzesView({super.key});
  @override
  State<ManageQuizzesView> createState() => _ManageQuizzesViewState();
}

class _ManageQuizzesViewState extends State<ManageQuizzesView> {
  int _rev = 0;
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final u = s.user!;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _editQuiz(context, s), icon: const Icon(Icons.add), label: const Text('اختبار جديد')),
      body: AsyncBody<List<Quiz>>(
        key: ValueKey(_rev),
        future: s.repo.quizzes(u),
        builder: (c, quizzes) {
          if (quizzes.isEmpty) return const EmptyState(icon: Icons.quiz_outlined, text: 'لا توجد اختبارات');
          return ListView(padding: const EdgeInsets.all(12), children: [
            for (final q in quizzes)
              Card(
                child: ListTile(
                  title: Text(q.title),
                  subtitle: Text('${q.durationMinutes} دقيقة'),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => QuestionsScreen(quiz: q))),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(icon: const Icon(Icons.bar_chart), tooltip: 'النتائج', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => QuizResultsScreen(quiz: q)))),
                    IconButton(icon: const Icon(Icons.delete_outline, color: MQ.danger), onPressed: () async {
                      if (!await confirm(context, 'حذف الاختبار وكل أسئلته ونتائجه؟')) return;
                      await guarded(context, () => s.repo.deleteQuiz(u, q.id), ok: 'تم الحذف');
                      setState(() => _rev++);
                    }),
                  ]),
                ),
              ),
          ]);
        },
      ),
    );
  }

  Future<void> _editQuiz(BuildContext context, AppState s) async {
    final courses = await s.repo.myCourses(s.user!);
    if (courses.isEmpty || !context.mounted) { showMsg(context, 'لا توجد كورسات متاحة', error: true); return; }
    final title = TextEditingController();
    final mins = TextEditingController(text: '10');
    var courseId = courses.first.id;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('اختبار جديد'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: title, decoration: const InputDecoration(labelText: 'العنوان')),
            const SizedBox(height: 8),
            TextField(controller: mins, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المدة بالدقائق')),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(value: courseId, items: [for (final c in courses) DropdownMenuItem(value: c.id, child: Text(c.title))], onChanged: (v) => set(() => courseId = v ?? courseId)),
          ]),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ'))],
        ),
      ),
    );
    if (ok != true || title.text.trim().isEmpty) return;
    await guarded(context, () => s.repo.saveQuiz(s.user!, Quiz(id: '', courseId: courseId, title: title.text.trim(), durationMinutes: int.tryParse(mins.text) ?? 10)), ok: 'تم الحفظ');
    setState(() => _rev++);
  }
}

class QuestionsScreen extends StatefulWidget {
  final Quiz quiz;
  const QuestionsScreen({super.key, required this.quiz});
  @override
  State<QuestionsScreen> createState() => _QuestionsScreenState();
}

class _QuestionsScreenState extends State<QuestionsScreen> {
  int _rev = 0;
  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return Scaffold(
      appBar: AppBar(title: Text('أسئلة: ${widget.quiz.title}')),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _add(context, s), icon: const Icon(Icons.add), label: const Text('سؤال')),
      body: AsyncBody<List<QuizQuestion>>(
        key: ValueKey(_rev),
        future: s.repo.questions(s.user!, widget.quiz.id),
        builder: (c, qs) => qs.isEmpty
            ? const EmptyState(icon: Icons.help_outline, text: 'لا توجد أسئلة')
            : ListView(padding: const EdgeInsets.all(12), children: [
                for (final q in qs)
                  Card(
                    child: ListTile(
                      title: Text(q.text),
                      subtitle: Text(q.type == QuestionType.essay ? 'مقالي • ${q.points} درجة' : 'اختيار من متعدد • ${q.points} درجة • الصحيحة: ${q.options[q.correctIndex ?? 0]}'),
                      trailing: IconButton(icon: const Icon(Icons.delete_outline, color: MQ.danger), onPressed: () async {
                        await guarded(context, () => s.repo.deleteQuestion(s.user!, q.id), ok: 'تم الحذف');
                        setState(() => _rev++);
                      }),
                    ),
                  ),
              ]),
      ),
    );
  }

  Future<void> _add(BuildContext context, AppState s) async {
    final text = TextEditingController();
    final opts = TextEditingController();
    final correct = TextEditingController(text: '1');
    final pts = TextEditingController(text: '1');
    var essay = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('سؤال جديد'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SwitchListTile(title: const Text('سؤال مقالي (تصحيح يدوي)'), value: essay, onChanged: (v) => set(() => essay = v)),
              TextField(controller: text, decoration: const InputDecoration(labelText: 'نص السؤال')),
              if (!essay) ...[
                TextField(controller: opts, maxLines: 4, decoration: const InputDecoration(labelText: 'الخيارات (كل خيار في سطر)')),
                TextField(controller: correct, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'رقم الإجابة الصحيحة (1 = أول خيار)')),
              ],
              TextField(controller: pts, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'الدرجة')),
            ]),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ'))],
        ),
      ),
    );
    if (ok != true || text.text.trim().isEmpty) return;
    final options = opts.text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    await guarded(
      context,
      () => s.repo.saveQuestion(s.user!, QuizQuestion(id: '', quizId: widget.quiz.id, text: text.text.trim(), type: essay ? QuestionType.essay : QuestionType.mcq, options: essay ? const [] : options, correctIndex: essay ? null : (int.tryParse(correct.text) ?? 1) - 1, points: int.tryParse(pts.text) ?? 1)),
      ok: 'تم الحفظ',
    );
    setState(() => _rev++);
  }
}
