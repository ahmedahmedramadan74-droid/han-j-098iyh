import 'package:flutter/material.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../models/models.dart';

void showMsg(BuildContext context, String text, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(text),
      backgroundColor: error ? MQ.danger : MQ.success,
      behavior: SnackBarBehavior.floating,
    ));
}

/// ينفّذ عملية ويعرض رسالة خطأ الصلاحيات/التحقق إن وُجدت. يُرجع true عند النجاح.
Future<bool> guarded(BuildContext context, Future<void> Function() op, {String? ok}) async {
  try {
    await op();
    if (ok != null && context.mounted) showMsg(context, ok);
    return true;
  } on PermissionDenied catch (e) {
    if (context.mounted) showMsg(context, e.message, error: true);
  } on AppError catch (e) {
    if (context.mounted) showMsg(context, e.message, error: true);
  }
  return false;
}

class AsyncBody<T> extends StatelessWidget {
  final Future<T> future;
  final Widget Function(BuildContext, T) builder;
  const AsyncBody({super.key, required this.future, required this.builder});
  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: future,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          if (s.hasError) return EmptyState(icon: Icons.error_outline, text: '${s.error}');
          return builder(c, s.data as T);
        },
      );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState({super.key, required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 48, color: MQ.muted),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: MQ.muted)),
          ]),
        ),
      );
}

class DemoBanner extends StatelessWidget {
  const DemoBanner({super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        color: MQ.warning,
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
        child: const Text(AppConfig.demoBannerText,
            textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.black87)),
      );
}

class CourseCover extends StatelessWidget {
  final Course course;
  final double height;
  const CourseCover({super.key, required this.course, this.height = 90});
  @override
  Widget build(BuildContext context) {
    final g = MQ.courseGradients[course.colorIndex % MQ.courseGradients.length];
    return Container(
      height: height,
      decoration: BoxDecoration(
          gradient: LinearGradient(colors: g, begin: Alignment.topRight, end: Alignment.bottomLeft),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(14))),
      alignment: Alignment.center,
      child: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 36),
    );
  }
}

Future<String?> promptText(BuildContext context, String title, {String hint = '', String initial = ''}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(controller: c, autofocus: true, decoration: InputDecoration(hintText: hint)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('حفظ')),
      ],
    ),
  );
}

Future<bool> confirm(BuildContext context, String text) async =>
    (await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: MQ.danger),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('تأكيد')),
        ],
      ),
    )) ??
    false;

String fmtDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
