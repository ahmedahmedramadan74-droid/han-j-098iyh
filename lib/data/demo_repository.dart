import '../models/models.dart';
import 'repository.dart';

/// مستودع بيانات تجريبية داخل الذاكرة — كل البيانات هنا وهمية (DEMO).
/// يطبّق نفس قواعد الصلاحيات التي كانت في api/query.php و api/rpc.php:
///  • الأدمن: كل شيء.
///  • المدرّس: محتوى واختبارات ودردشة كورساته المُسنَدة فقط، وعرض الطلاب فقط
///    (لا إضافة/تعديل/حذف/تسجيل طلاب).
///  • الطالب: كورساته المسجّل بها فقط، ولا يرى الإجابات الصحيحة ولا بيانات الطلاب.
class DemoRepository implements Repository {
  static const demoVideo = 'assets/demo/demo_lesson.mp4';

  int _seq = 100;
  String _id(String p) => '$p${_seq++}';

  // حسابات تجريبية (كلمات مرورها معروضة صراحةً في شاشة الدخول كبيانات DEMO).
  final Map<String, String> _passwords = {
    'demo_admin': 'Admin@demo1',
    'demo_teacher': 'Teacher@demo1',
    'demo_student': 'Student@demo1',
    'demo_student2': 'Student@demo1',
  };
  final List<AppUser> _users = [
    const AppUser(id: 'u_admin', username: 'demo_admin', name: 'مدير المنصة (تجريبي)', role: UserRole.admin, email: 'admin@demo.local'),
    const AppUser(id: 'u_teacher', username: 'demo_teacher', name: 'أ. سلمى المدرّسة (تجريبي)', role: UserRole.teacher, email: 'teacher@demo.local'),
    const AppUser(id: 'u_s1', username: 'demo_student', name: 'أحمد الطالب (تجريبي)', role: UserRole.student, email: 'student@demo.local'),
    const AppUser(id: 'u_s2', username: 'demo_student2', name: 'ليلى الطالبة (تجريبي)', role: UserRole.student),
  ];

  final List<LearningPath> _paths = [
    const LearningPath(id: 'p1', title: 'مسار تطوير الويب', description: 'من الأساسيات حتى بناء واجهات احترافية'),
    const LearningPath(id: 'p2', title: 'مسار اللغات', description: 'تأسيس قوي في اللغة العربية'),
  ];
  final List<Course> _courses = [
    const Course(id: 'c1', title: 'أساسيات البرمجة', category: 'برمجة', instructor: 'أ. سلمى', duration: '8 ساعات', pathId: 'p1', colorIndex: 0, description: 'مقدمة عملية في التفكير البرمجي والخوارزميات.'),
    const Course(id: 'c2', title: 'تصميم واجهات المستخدم', category: 'تصميم', instructor: 'أ. سلمى', duration: '6 ساعات', pathId: 'p1', colorIndex: 1, description: 'مبادئ التصميم وتجربة المستخدم.'),
    const Course(id: 'c3', title: 'النحو العربي', category: 'لغات', instructor: 'أ. خالد', duration: '10 ساعات', pathId: 'p2', colorIndex: 2, description: 'قواعد النحو مع تطبيقات.'),
    const Course(id: 'c4', title: 'الرياضيات المتقدمة', category: 'رياضيات', instructor: 'أ. منى', duration: '12 ساعة', colorIndex: 3, description: 'التفاضل والتكامل.'),
  ];
  final List<Lesson> _lessons = [
    const Lesson(id: 'l1', courseId: 'c1', title: 'مقدمة الدورة (فيديو تجريبي)', type: LessonType.video, duration: '00:20', source: DemoRepository.demoVideo, position: 1),
    const Lesson(id: 'l2', courseId: 'c1', title: 'تسجيل الحلقة الأولى', type: LessonType.record, duration: '00:20', source: DemoRepository.demoVideo, position: 2),
    const Lesson(id: 'l3', courseId: 'c1', title: 'ملزمة المتغيرات (PDF تجريبي)', type: LessonType.pdf, duration: '12 صفحة', position: 3),
    const Lesson(id: 'l4', courseId: 'c2', title: 'مبادئ اللون (فيديو تجريبي)', type: LessonType.video, duration: '00:20', source: DemoRepository.demoVideo, position: 1),
    const Lesson(id: 'l5', courseId: 'c3', title: 'الجملة الاسمية', type: LessonType.video, duration: '00:20', source: DemoRepository.demoVideo, position: 1),
    const Lesson(id: 'l6', courseId: 'c3', title: 'خريطة الإعراب (صورة)', type: LessonType.image, position: 2),
    const Lesson(id: 'l7', courseId: 'c4', title: 'مدخل إلى التفاضل', type: LessonType.video, duration: '00:20', source: DemoRepository.demoVideo, position: 1),
  ];
  final List<Quiz> _quizzes = [
    const Quiz(id: 'z1', courseId: 'c1', title: 'اختبار المتغيرات', description: 'اختبار قصير (تجريبي)', durationMinutes: 10),
    const Quiz(id: 'z2', courseId: 'c3', title: 'اختبار الجملة الاسمية', durationMinutes: 5),
  ];
  final List<QuizQuestion> _questions = [
    const QuizQuestion(id: 'q1', quizId: 'z1', text: 'أي مما يلي يُعد اسم متغير صحيحاً في أغلب اللغات؟', type: QuestionType.mcq, options: ['1abc', 'my_var', 'my-var', 'my var'], correctIndex: 1, points: 2),
    const QuizQuestion(id: 'q2', quizId: 'z1', text: 'ماذا ينتج عن 3 + 4 * 2 ؟', type: QuestionType.mcq, options: ['14', '11', '10', '9'], correctIndex: 1, points: 2),
    const QuizQuestion(id: 'q3', quizId: 'z1', text: 'اشرح بكلمات بسيطة ما هو المتغير.', type: QuestionType.essay, points: 4),
    const QuizQuestion(id: 'q4', quizId: 'z2', text: 'المبتدأ في الجملة الاسمية يكون:', type: QuestionType.mcq, options: ['مرفوعاً', 'منصوباً', 'مجروراً'], correctIndex: 0, points: 1),
  ];
  final List<QuizAttempt> _attempts = [];

  final Map<String, Set<String>> _enroll = {'u_s1': {'c1', 'c3'}}; // طالب -> كورسات
  final Map<String, Set<String>> _pathEnroll = {'u_s2': {'p1'}};
  final Map<String, Set<String>> _teacherCourses = {'u_teacher': {'c1', 'c2'}};
  final Map<String, Set<String>> _completed = {};

  final List<AppNotification> _notifs = [
    AppNotification(id: 'n1', title: 'مرحباً بك في مَقْلَمَة', body: 'هذه إشعارات تجريبية.', createdAt: DateTime(2026, 10, 1, 9)),
    AppNotification(id: 'n2', userId: 'u_s1', title: 'تمت إضافة درس جديد', body: 'تمت إضافة «مقدمة الدورة» إلى أساسيات البرمجة.', createdAt: DateTime(2026, 10, 5, 12)),
  ];
  final Set<String> _readNotifs = {};
  final List<LiveStream> _live = [
    const LiveStream(id: 'lv1', title: 'بث مباشر تجريبي — مراجعة الأسبوع', courseId: 'c1', url: DemoRepository.demoVideo),
  ];
  final Map<String, bool> _chatOpen = {};
  final List<ChatMessage> _messages = [
    ChatMessage(id: 'm1', courseId: 'c1', userId: 'u_teacher', userName: 'أ. سلمى المدرّسة (تجريبي)', userRole: UserRole.teacher, text: 'أهلاً بكم في دردشة الكورس (رسالة تجريبية).', pinned: true, createdAt: DateTime(2026, 10, 6, 10)),
  ];
  final List<RegistrationRequest> _requests = [
    RegistrationRequest(id: 'r1', name: 'سارة (طلب تجريبي)', username: 'sara_demo', email: 'sara@demo.local', phone: '0100000000', requestedRole: UserRole.student, createdAt: DateTime(2026, 10, 10)),
  ];
  final Map<String, String> _requestPasswords = {'r1': 'Demo@12345'};
  final Map<String, String> _sessions = {}; // طالب -> deviceId النشط

  // ---------- مساعدات الصلاحيات ----------
  AppUser _need(AppUser? u) => u ?? (throw const PermissionDenied('يجب تسجيل الدخول'));
  void _admin(AppUser u) { if (!u.isAdmin) throw const PermissionDenied('للأدمن فقط'); }
  void _staff(AppUser u) { if (!u.isStaff) throw const PermissionDenied('للمدرّس أو الأدمن فقط'); }

  Course? _course(String id) {
    for (final c in _courses) { if (c.id == id) return c; }
    return null;
  }

  bool _staffOwns(AppUser u, String courseId) {
    if (u.isAdmin) return true;
    if (u.isTeacher) return (_teacherCourses[u.id] ?? {}).contains(courseId);
    return false;
  }

  bool _studentHasCourse(String studentId, String courseId) {
    if ((_enroll[studentId] ?? {}).contains(courseId)) return true;
    final c = _course(courseId);
    return c?.pathId != null && (_pathEnroll[studentId] ?? {}).contains(c!.pathId);
  }

  bool _canAccess(AppUser u, String courseId) =>
      u.isStaff ? _staffOwns(u, courseId) : _studentHasCourse(u.id, courseId);

  Quiz? _quiz(String id) { for (final q in _quizzes) { if (q.id == id) return q; } return null; }

  // ---------- الدخول ----------
  @override
  Future<AppUser> login(String login, String password, String deviceId) async {
    final key = login.trim().toLowerCase();
    for (final u in _users) {
      if (u.username == key || (u.email.isNotEmpty && u.email == key)) {
        if (_passwords[u.username] != password) break;
        if (u.isStudent) _sessions[u.id] = deviceId; // جلسة الجهاز الواحد: الدخول الجديد يطرد القديم
        return u;
      }
    }
    throw const AppError('بيانات الدخول غير صحيحة');
  }

  @override
  Future<void> logout(AppUser user) async {
    if (user.isStudent) _sessions.remove(user.id);
  }

  @override
  Future<bool> isSessionActive(AppUser user, String deviceId) async =>
      !user.isStudent || _sessions[user.id] == deviceId; // الأدمن والمدرّس مستثنون

  /// للتجربة فقط: يحاكي دخول نفس الطالب من جهاز آخر.
  void demoSimulateOtherDeviceLogin(String userId) => _sessions[userId] = 'other-device';

  @override
  Future<void> submitRegistration({required String name, required String username, String email = '', String phone = '', required String password, required UserRole role}) async {
    final uname = username.trim().toLowerCase();
    if (name.trim().isEmpty || uname.isEmpty || password.length < 6) throw const AppError('أكمل الحقول (كلمة المرور 6 أحرف فأكثر)');
    if (role == UserRole.admin) throw const PermissionDenied('لا يمكن طلب حساب أدمن');
    if (_users.any((x) => x.username == uname) || _requests.any((r) => r.username == uname)) throw const AppError('اسم المستخدم مستخدم بالفعل');
    final id = _id('r');
    _requests.add(RegistrationRequest(id: id, name: name.trim(), username: uname, email: email, phone: phone, requestedRole: role, createdAt: DateTime.now()));
    _requestPasswords[id] = password;
  }

  // ---------- الكتالوج ----------
  @override
  Future<List<Course>> catalog() async => List.of(_courses);

  @override
  Future<List<Course>> myCourses(AppUser u) async {
    _need(u);
    return _courses.where((c) => _canAccess(u, c.id) || u.isAdmin).toList();
  }

  @override
  Future<List<LearningPath>> paths(AppUser u) async {
    if (u.isTeacher) return [];
    if (u.isAdmin) return List.of(_paths);
    final mine = _pathEnroll[u.id] ?? {};
    return _paths.where((p) => mine.contains(p.id)).toList();
  }

  @override
  Future<bool> hasCourseAccess(AppUser u, Course c) async => u.isAdmin || _canAccess(u, c.id);

  @override
  Future<List<Lesson>> lessons(AppUser u, String courseId) async {
    if (!(u.isAdmin || _canAccess(u, courseId))) return []; // غير مسجّل: قائمة فارغة كما في الخادم
    final l = _lessons.where((x) => x.courseId == courseId).toList();
    l.sort((a, b) => a.position.compareTo(b.position));
    return l;
  }

  @override
  Future<Set<String>> completedLessons(AppUser u) async => Set.of(_completed[u.id] ?? {});

  @override
  Future<void> setLessonCompleted(AppUser u, String lessonId, bool done) async {
    if (!u.isStudent) throw const PermissionDenied('تسجيل الإكمال للطلاب فقط');
    final set = _completed.putIfAbsent(u.id, () => {});
    done ? set.add(lessonId) : set.remove(lessonId);
  }

  // ---------- إدارة المحتوى ----------
  @override
  Future<void> saveCourse(AppUser u, Course c) async {
    _admin(u);
    final i = _courses.indexWhere((x) => x.id == c.id);
    if (i >= 0) { _courses[i] = c; } else { _courses.add(Course(id: _id('c'), title: c.title, category: c.category, description: c.description, instructor: c.instructor, duration: c.duration, pathId: c.pathId, colorIndex: _courses.length % 4)); }
  }

  @override
  Future<void> deleteCourse(AppUser u, String id) async {
    _admin(u);
    _courses.removeWhere((c) => c.id == id);
    _lessons.removeWhere((l) => l.courseId == id);
    final qs = _quizzes.where((q) => q.courseId == id).map((q) => q.id).toSet();
    _quizzes.removeWhere((q) => qs.contains(q.id));
    _questions.removeWhere((q) => qs.contains(q.quizId));
  }

  @override
  Future<void> savePath(AppUser u, LearningPath p) async {
    _admin(u);
    final i = _paths.indexWhere((x) => x.id == p.id);
    if (i >= 0) { _paths[i] = p; } else { _paths.add(LearningPath(id: _id('p'), title: p.title, description: p.description)); }
  }

  @override
  Future<void> deletePath(AppUser u, String id) async {
    _admin(u);
    _paths.removeWhere((p) => p.id == id);
  }

  @override
  Future<void> addLesson(AppUser u, Lesson l) async {
    _staff(u);
    if (!_staffOwns(u, l.courseId)) throw const PermissionDenied('هذا الكورس غير مُسنَد إليك');
    _lessons.add(Lesson(id: _id('l'), courseId: l.courseId, title: l.title, type: l.type, duration: l.duration, source: l.source ?? (l.isMedia ? DemoRepository.demoVideo : null), position: _lessons.length + 1));
  }

  @override
  Future<void> deleteLesson(AppUser u, String lessonId) async {
    _staff(u);
    final i = _lessons.indexWhere((l) => l.id == lessonId);
    if (i < 0) return;
    if (!_staffOwns(u, _lessons[i].courseId)) throw const PermissionDenied('هذا الكورس غير مُسنَد إليك');
    _lessons.removeAt(i);
  }

  // ---------- الاختبارات ----------
  @override
  Future<List<Quiz>> quizzes(AppUser u) async =>
      _quizzes.where((q) => u.isAdmin || _canAccess(u, q.courseId)).toList();

  @override
  Future<List<QuizQuestion>> questions(AppUser u, String quizId) async {
    final qz = _quiz(quizId);
    if (qz == null || !(u.isAdmin || _canAccess(u, qz.courseId))) return [];
    final list = _questions.where((q) => q.quizId == quizId).toList();
    return u.isStudent ? list.map((q) => q.hideAnswer()).toList() : list; // لا تُكشف الإجابات للطالب
  }

  @override
  Future<void> saveQuiz(AppUser u, Quiz q) async {
    _staff(u);
    if (!_staffOwns(u, q.courseId)) throw const PermissionDenied('هذا الكورس غير مُسنَد إليك');
    final i = _quizzes.indexWhere((x) => x.id == q.id);
    if (i >= 0) {
      if (!_staffOwns(u, _quizzes[i].courseId)) throw const PermissionDenied();
      _quizzes[i] = q;
    } else {
      _quizzes.add(Quiz(id: _id('z'), courseId: q.courseId, title: q.title, description: q.description, durationMinutes: q.durationMinutes < 1 ? 1 : q.durationMinutes));
    }
  }

  @override
  Future<void> deleteQuiz(AppUser u, String quizId) async {
    _staff(u);
    final qz = _quiz(quizId);
    if (qz == null) return;
    if (!_staffOwns(u, qz.courseId)) throw const PermissionDenied();
    _quizzes.removeWhere((q) => q.id == quizId);
    _questions.removeWhere((q) => q.quizId == quizId);
    _attempts.removeWhere((a) => a.quizId == quizId);
  }

  @override
  Future<void> saveQuestion(AppUser u, QuizQuestion q) async {
    _staff(u);
    final qz = _quiz(q.quizId);
    if (qz == null || !_staffOwns(u, qz.courseId)) throw const PermissionDenied();
    if (q.type == QuestionType.mcq && (q.options.length < 2 || q.correctIndex == null || q.correctIndex! >= q.options.length)) {
      throw const AppError('سؤال الاختيار يحتاج خيارين على الأقل وإجابة صحيحة');
    }
    final i = _questions.indexWhere((x) => x.id == q.id);
    if (i >= 0) { _questions[i] = q; } else {
      _questions.add(QuizQuestion(id: _id('q'), quizId: q.quizId, text: q.text, type: q.type, options: q.options, correctIndex: q.correctIndex, points: q.points < 1 ? 1 : q.points));
    }
  }

  @override
  Future<void> deleteQuestion(AppUser u, String questionId) async {
    _staff(u);
    final i = _questions.indexWhere((q) => q.id == questionId);
    if (i < 0) return;
    final qz = _quiz(_questions[i].quizId);
    if (qz == null || !_staffOwns(u, qz.courseId)) throw const PermissionDenied();
    _questions.removeAt(i);
  }

  @override
  Future<QuizAttempt> submitQuiz(AppUser u, String quizId, Map<String, String> answers) async {
    if (!u.isStudent) throw const PermissionDenied('تسليم الاختبارات للطلاب فقط');
    final qz = _quiz(quizId);
    if (qz == null || !_canAccess(u, qz.courseId)) throw const PermissionDenied('هذا الاختبار غير متاح لك');
    if (_attempts.any((a) => a.quizId == quizId && a.userId == u.id)) throw const AppError('سبق أن أديت هذا الاختبار');
    final qs = _questions.where((q) => q.quizId == quizId).toList();
    final clean = <String, String>{for (final q in qs) if (answers[q.id] != null) q.id: answers[q.id]!};
    final attempt = QuizAttempt(
      id: _id('a'), quizId: quizId, userId: u.id, answers: clean,
      score: _mcqScore(qs, clean), maxScore: qs.fold(0, (s, q) => s + q.points),
      grading: qs.any((q) => q.type == QuestionType.essay) ? GradingStatus.pending : GradingStatus.none,
      essayGrades: const {}, submittedAt: DateTime.now(),
    );
    _attempts.add(attempt); // التصحيح يتم هنا (الخادم) وليس في الواجهة
    return attempt;
  }

  int _mcqScore(List<QuizQuestion> qs, Map<String, String> answers) {
    var s = 0;
    for (final q in qs) {
      if (q.type == QuestionType.mcq && answers[q.id] == '${q.correctIndex}') s += q.points;
    }
    return s;
  }

  @override
  Future<List<QuizAttempt>> myAttempts(AppUser u) async => _attempts.where((a) => a.userId == u.id).toList();

  @override
  Future<List<QuizAttempt>> attemptsForQuiz(AppUser u, String quizId) async {
    _staff(u);
    final qz = _quiz(quizId);
    if (qz == null || !_staffOwns(u, qz.courseId)) throw const PermissionDenied();
    return _attempts.where((a) => a.quizId == quizId).toList();
  }

  @override
  Future<void> gradeEssays(AppUser u, String attemptId, Map<String, int> grades) async {
    _staff(u);
    final i = _attempts.indexWhere((a) => a.id == attemptId);
    if (i < 0) throw const AppError('المحاولة غير موجودة');
    final a = _attempts[i];
    final qz = _quiz(a.quizId);
    if (qz == null || !_staffOwns(u, qz.courseId)) throw const PermissionDenied();
    final qs = _questions.where((q) => q.quizId == a.quizId).toList();
    final essays = qs.where((q) => q.type == QuestionType.essay).toList();
    final merged = Map<String, int>.of(a.essayGrades);
    for (final q in essays) {
      final g = grades[q.id];
      if (g != null) merged[q.id] = g.clamp(0, q.points).toInt(); // لا تتجاوز الدرجة العظمى
    }
    final essayTotal = merged.values.fold(0, (s, v) => s + v);
    _attempts[i] = QuizAttempt(
      id: a.id, quizId: a.quizId, userId: a.userId, answers: a.answers,
      score: _mcqScore(qs, a.answers) + essayTotal, maxScore: a.maxScore,
      grading: essays.every((q) => merged.containsKey(q.id)) ? GradingStatus.graded : GradingStatus.pending,
      essayGrades: merged, submittedAt: a.submittedAt,
    );
  }

  // ---------- المستخدمون ----------
  @override
  Future<List<AppUser>> students(AppUser u) async {
    _staff(u); // الطالب مرفوض
    final all = _users.where((x) => x.isStudent);
    if (u.isAdmin) return all.toList();
    return all.where((s) => (_teacherCourses[u.id] ?? {}).any((c) => _studentHasCourse(s.id, c))).toList();
  }

  @override
  Future<Set<String>> enrolledCourseIds(AppUser u, String studentId) async {
    _staff(u);
    final ids = _courses.map((c) => c.id).where((c) => _studentHasCourse(studentId, c)).toSet();
    return u.isAdmin ? ids : ids.where((c) => _staffOwns(u, c)).toSet();
  }

  @override
  Future<void> createStudent(AppUser u, {required String name, required String username, required String password}) async {
    _admin(u); // المدرّس عرض فقط
    _addUser(name, username, password, UserRole.student);
  }

  void _addUser(String name, String username, String password, UserRole role) {
    final uname = username.trim().toLowerCase();
    if (name.trim().isEmpty || uname.isEmpty || password.length < 6) throw const AppError('أكمل الحقول (كلمة المرور 6 أحرف فأكثر)');
    if (_users.any((x) => x.username == uname)) throw const AppError('اسم المستخدم مستخدم بالفعل');
    _users.add(AppUser(id: _id('u'), username: uname, name: name.trim(), role: role));
    _passwords[uname] = password;
  }

  @override
  Future<void> setEnrollment(AppUser u, String studentId, String courseId, bool enrolled) async {
    _admin(u);
    final s = _enroll.putIfAbsent(studentId, () => {});
    enrolled ? s.add(courseId) : s.remove(courseId);
  }

  @override
  Future<List<AppUser>> teachers(AppUser u) async { _admin(u); return _users.where((x) => x.isTeacher).toList(); }

  @override
  Future<void> createTeacher(AppUser u, {required String name, required String username, required String password}) async {
    _admin(u);
    _addUser(name, username, password, UserRole.teacher);
  }

  @override
  Future<Set<String>> teacherCourseIds(AppUser u, String teacherId) async { _admin(u); return Set.of(_teacherCourses[teacherId] ?? {}); }

  @override
  Future<void> setTeacherCourse(AppUser u, String teacherId, String courseId, bool assigned) async {
    _admin(u);
    final s = _teacherCourses.putIfAbsent(teacherId, () => {});
    assigned ? s.add(courseId) : s.remove(courseId);
  }

  @override
  Future<List<RegistrationRequest>> registrationRequests(AppUser u) async { _admin(u); return List.of(_requests); }

  @override
  Future<void> resolveRegistration(AppUser u, String requestId, bool approve) async {
    _admin(u);
    final i = _requests.indexWhere((r) => r.id == requestId);
    if (i < 0) return;
    final r = _requests.removeAt(i);
    final pw = _requestPasswords.remove(requestId) ?? '';
    if (approve) _addUser(r.name, r.username, pw, r.requestedRole);
  }

  @override
  Future<AppUser> updateProfile(AppUser u, {required String name, String email = ''}) async {
    if (name.trim().isEmpty) throw const AppError('الاسم مطلوب');
    final i = _users.indexWhere((x) => x.id == u.id);
    final updated = u.copyWith(name: name.trim(), email: email.trim());
    if (i >= 0) _users[i] = updated; // الدور لا يتغير أبداً من هنا
    return updated;
  }

  // ---------- الإشعارات / البث / الدردشة ----------
  @override
  Future<List<AppNotification>> notifications(AppUser u) async {
    final l = _notifs.where((n) => n.userId == null || n.userId == u.id).map((n) => _readNotifs.contains('${u.id}:${n.id}') ? n.asRead() : n).toList();
    l.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return l;
  }

  @override
  Future<void> markNotificationRead(AppUser u, String id) async {
    _readNotifs.add('${u.id}:$id');
  }

  @override
  Future<List<LiveStream>> liveStreams(AppUser u) async =>
      _live.where((s) => s.active && (s.courseId == null || u.isAdmin || _canAccess(u, s.courseId!))).toList();

  @override
  Future<void> startLive(AppUser u, {required String title, required String courseId, required String url}) async {
    _staff(u);
    if (!_staffOwns(u, courseId)) throw const PermissionDenied('هذا الكورس غير مُسنَد إليك');
    _live.add(LiveStream(id: _id('lv'), title: title, courseId: courseId, url: url.isEmpty ? DemoRepository.demoVideo : url));
    _notifs.add(AppNotification(id: _id('n'), title: 'بث مباشر جديد', body: title, createdAt: DateTime.now()));
  }

  @override
  Future<void> stopLive(AppUser u, String id) async {
    _staff(u);
    final i = _live.indexWhere((s) => s.id == id);
    if (i < 0) return;
    final cid = _live[i].courseId;
    if (cid != null && !_staffOwns(u, cid)) throw const PermissionDenied();
    _live.removeAt(i);
  }

  void _chatAccess(AppUser u, String courseId) {
    if (!(u.isAdmin || _canAccess(u, courseId))) throw const PermissionDenied('لا تملك صلاحية دردشة هذا الكورس');
  }

  @override
  Future<bool> chatIsOpen(AppUser u, String courseId) async { _chatAccess(u, courseId); return _chatOpen[courseId] ?? true; }

  @override
  Future<void> setChatOpen(AppUser u, String courseId, bool open) async {
    _staff(u);
    if (!_staffOwns(u, courseId)) throw const PermissionDenied();
    _chatOpen[courseId] = open;
  }

  @override
  Future<List<ChatMessage>> chatMessages(AppUser u, String courseId) async {
    _chatAccess(u, courseId);
    final l = _messages.where((m) => m.courseId == courseId).toList();
    l.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return l;
  }

  @override
  Future<void> sendChatMessage(AppUser u, String courseId, String text) async {
    _chatAccess(u, courseId);
    if (u.isStudent && !(_chatOpen[courseId] ?? true)) throw const AppError('الدردشة مغلقة حالياً');
    final t = text.trim();
    if (t.isEmpty) return;
    _messages.add(ChatMessage(id: _id('m'), courseId: courseId, userId: u.id, userName: u.name, userRole: u.role, text: t, createdAt: DateTime.now()));
  }

  @override
  Future<void> pinChatMessage(AppUser u, String messageId, bool pin) async {
    _staff(u);
    final i = _messages.indexWhere((m) => m.id == messageId);
    if (i < 0) return;
    if (!_staffOwns(u, _messages[i].courseId)) throw const PermissionDenied();
    _messages[i] = _messages[i].withPinned(pin);
  }

  @override
  Future<void> deleteChatMessage(AppUser u, String messageId) async {
    final i = _messages.indexWhere((m) => m.id == messageId);
    if (i < 0) return;
    final m = _messages[i];
    if (!(m.userId == u.id || (u.isStaff && _staffOwns(u, m.courseId)))) throw const PermissionDenied();
    _messages.removeAt(i);
  }
}
