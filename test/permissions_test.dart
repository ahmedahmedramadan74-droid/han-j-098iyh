import 'package:flutter_test/flutter_test.dart';
import 'package:maqlama/data/demo_repository.dart';
import 'package:maqlama/models/models.dart';

void main() {
  late DemoRepository repo;
  late AppUser admin, teacher, student, student2;

  setUp(() async {
    repo = DemoRepository();
    admin = await repo.login('demo_admin', 'Admin@demo1', 'd1');
    teacher = await repo.login('demo_teacher', 'Teacher@demo1', 'd2');
    student = await repo.login('demo_student', 'Student@demo1', 'd3');
    student2 = await repo.login('demo_student2', 'Student@demo1', 'd4');
  });

  test('wrong password is rejected', () async {
    await expectLater(() => repo.login('demo_admin', 'bad', 'x'), throwsA(isA<AppError>()));
  });

  test('student only sees enrolled courses (direct or via path)', () async {
    expect((await repo.myCourses(student)).map((c) => c.id).toSet(), {'c1', 'c3'});
    expect((await repo.myCourses(student2)).map((c) => c.id).toSet(), {'c1', 'c2'});
  });

  test('student cannot read lessons of a course they are not enrolled in', () async {
    expect(await repo.lessons(student, 'c4'), isEmpty);
    expect(await repo.lessons(student, 'c1'), isNotEmpty);
  });

  test('student never receives correct answers', () async {
    final qs = await repo.questions(student, 'z1');
    expect(qs, isNotEmpty);
    expect(qs.every((q) => q.correctIndex == null), isTrue);
    final tq = await repo.questions(teacher, 'z1');
    expect(tq.any((q) => q.correctIndex != null), isTrue);
  });

  test('student cannot list students or manage anything', () async {
    await expectLater(() => repo.students(student), throwsA(isA<PermissionDenied>()));
    await expectLater(() => repo.saveCourse(student, const Course(id: '', title: 'x')), throwsA(isA<PermissionDenied>()));
    await expectLater(() => repo.teachers(student), throwsA(isA<PermissionDenied>()));
    await expectLater(() => repo.registrationRequests(student), throwsA(isA<PermissionDenied>()));
  });

  test('teacher is view-only for students: cannot create or enroll', () async {
    expect((await repo.students(teacher)).isNotEmpty, isTrue);
    await expectLater(() => repo.createStudent(teacher, name: 'x', username: 'xx', password: '123456'), throwsA(isA<PermissionDenied>()));
    await expectLater(() => repo.setEnrollment(teacher, student.id, 'c2', true), throwsA(isA<PermissionDenied>()));
  });

  test('teacher cannot manage courses/paths/teachers/requests (admin only)', () async {
    await expectLater(() => repo.deleteCourse(teacher, 'c1'), throwsA(isA<PermissionDenied>()));
    await expectLater(() => repo.savePath(teacher, const LearningPath(id: '', title: 'x')), throwsA(isA<PermissionDenied>()));
    await expectLater(() => repo.createTeacher(teacher, name: 'x', username: 'yy', password: '123456'), throwsA(isA<PermissionDenied>()));
    await expectLater(() => repo.setTeacherCourse(teacher, teacher.id, 'c4', true), throwsA(isA<PermissionDenied>()));
  });

  test('teacher scope: only assigned courses (c1,c2), not c3/c4', () async {
    expect((await repo.myCourses(teacher)).map((c) => c.id).toSet(), {'c1', 'c2'});
    await expectLater(() => repo.addLesson(teacher, const Lesson(id: '', courseId: 'c3', title: 't', type: LessonType.pdf)), throwsA(isA<PermissionDenied>()));
    await expectLater(() => repo.attemptsForQuiz(teacher, 'z2'), throwsA(isA<PermissionDenied>()));
    await expectLater(() => repo.setChatOpen(teacher, 'c3', false), throwsA(isA<PermissionDenied>()));
    await repo.addLesson(teacher, const Lesson(id: '', courseId: 'c1', title: 'جديد', type: LessonType.pdf)); // مسموح
  });

  test('teacher cannot see paths', () async {
    expect(await repo.paths(teacher), isEmpty);
  });

  test('quiz: server-side grading, one attempt only, essay stays pending until graded', () async {
    final a = await repo.submitQuiz(student, 'z1', {'q1': '1', 'q2': '0', 'q3': 'المتغير مكان لتخزين قيمة'});
    expect(a.score, 2); // q1 صحيحة فقط
    expect(a.maxScore, 8);
    expect(a.grading, GradingStatus.pending);
    await expectLater(() => repo.submitQuiz(student, 'z1', {}), throwsA(isA<AppError>()));
    await repo.gradeEssays(teacher, a.id, {'q3': 99}); // تُقصّ للحد الأعلى 4
    final graded = (await repo.attemptsForQuiz(teacher, 'z1')).first;
    expect(graded.score, 6);
    expect(graded.grading, GradingStatus.graded);
  });

  test('student cannot submit a quiz of a course they are not enrolled in', () async {
    await expectLater(() => repo.submitQuiz(student2, 'z2', {}), throwsA(isA<PermissionDenied>()));
  });

  test('chat: closed chat blocks students but not staff', () async {
    await repo.setChatOpen(teacher, 'c1', false);
    await expectLater(() => repo.sendChatMessage(student, 'c1', 'hi'), throwsA(isA<AppError>()));
    await repo.sendChatMessage(teacher, 'c1', 'مرحباً');
  });

  test('single-device session: new login kicks the old device (students only)', () async {
    expect(await repo.isSessionActive(student, 'd3'), isTrue);
    await repo.login('demo_student', 'Student@demo1', 'phone-2');
    expect(await repo.isSessionActive(student, 'd3'), isFalse);
    expect(await repo.isSessionActive(teacher, 'anything'), isTrue);
  });

  test('registration request -> admin approval creates the account', () async {
    await repo.submitRegistration(name: 'جديد', username: 'newuser', password: 'abcdef', role: UserRole.student);
    final reqs = await repo.registrationRequests(admin);
    final r = reqs.firstWhere((x) => x.username == 'newuser');
    await repo.resolveRegistration(admin, r.id, true);
    expect((await repo.login('newuser', 'abcdef', 'dx')).role, UserRole.student);
    await expectLater(() => repo.submitRegistration(name: 'x', username: 'adm', password: 'abcdef', role: UserRole.admin), throwsA(isA<PermissionDenied>()));
  });
}
