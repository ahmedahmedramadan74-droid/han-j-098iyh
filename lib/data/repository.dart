import '../models/models.dart';

/// واجهة الوصول للبيانات. كل قواعد الصلاحيات تُفرض داخل التنفيذ (وليس في الواجهة فقط)
/// — تماماً كما يفعل api/query.php و api/rpc.php في النسخة الأصلية.
abstract class Repository {
  // --- الدخول والجلسة ---
  Future<AppUser> login(String login, String password, String deviceId);
  Future<void> logout(AppUser user);
  Future<bool> isSessionActive(AppUser user, String deviceId);
  Future<void> submitRegistration(
      {required String name, required String username, String email = '', String phone = '',
       required String password, required UserRole role});

  // --- الكتالوج ---
  Future<List<Course>> catalog();
  Future<List<Course>> myCourses(AppUser u);
  Future<List<LearningPath>> paths(AppUser u);
  Future<bool> hasCourseAccess(AppUser u, Course c);
  Future<List<Lesson>> lessons(AppUser u, String courseId);
  Future<Set<String>> completedLessons(AppUser u);
  Future<void> setLessonCompleted(AppUser u, String lessonId, bool done);

  // --- إدارة المحتوى ---
  Future<void> saveCourse(AppUser u, Course c); // أدمن فقط
  Future<void> deleteCourse(AppUser u, String id); // أدمن فقط
  Future<void> savePath(AppUser u, LearningPath p); // أدمن فقط
  Future<void> deletePath(AppUser u, String id); // أدمن فقط
  Future<void> addLesson(AppUser u, Lesson l); // أدمن أو مدرّس الكورس
  Future<void> deleteLesson(AppUser u, String lessonId);

  // --- الاختبارات ---
  Future<List<Quiz>> quizzes(AppUser u);
  Future<List<QuizQuestion>> questions(AppUser u, String quizId);
  Future<void> saveQuiz(AppUser u, Quiz q);
  Future<void> deleteQuiz(AppUser u, String quizId);
  Future<void> saveQuestion(AppUser u, QuizQuestion q);
  Future<void> deleteQuestion(AppUser u, String questionId);
  Future<QuizAttempt> submitQuiz(AppUser u, String quizId, Map<String, String> answers);
  Future<List<QuizAttempt>> myAttempts(AppUser u);
  Future<List<QuizAttempt>> attemptsForQuiz(AppUser u, String quizId);
  Future<void> gradeEssays(AppUser u, String attemptId, Map<String, int> grades);

  // --- المستخدمون ---
  Future<List<AppUser>> students(AppUser u); // أدمن: الكل — مدرّس: طلاب كورساته (عرض فقط)
  Future<Set<String>> enrolledCourseIds(AppUser u, String studentId);
  Future<void> createStudent(AppUser u, {required String name, required String username, required String password}); // أدمن
  Future<void> setEnrollment(AppUser u, String studentId, String courseId, bool enrolled); // أدمن
  Future<List<AppUser>> teachers(AppUser u); // أدمن
  Future<void> createTeacher(AppUser u, {required String name, required String username, required String password}); // أدمن
  Future<Set<String>> teacherCourseIds(AppUser u, String teacherId); // أدمن
  Future<void> setTeacherCourse(AppUser u, String teacherId, String courseId, bool assigned); // أدمن
  Future<List<RegistrationRequest>> registrationRequests(AppUser u); // أدمن
  Future<void> resolveRegistration(AppUser u, String requestId, bool approve); // أدمن
  Future<AppUser> updateProfile(AppUser u, {required String name, String email = ''});

  // --- الإشعارات والبث والدردشة ---
  Future<List<AppNotification>> notifications(AppUser u);
  Future<void> markNotificationRead(AppUser u, String id);
  Future<List<LiveStream>> liveStreams(AppUser u);
  Future<void> startLive(AppUser u, {required String title, required String courseId, required String url});
  Future<void> stopLive(AppUser u, String id);
  Future<bool> chatIsOpen(AppUser u, String courseId);
  Future<void> setChatOpen(AppUser u, String courseId, bool open); // مدرّس الكورس أو أدمن
  Future<List<ChatMessage>> chatMessages(AppUser u, String courseId);
  Future<void> sendChatMessage(AppUser u, String courseId, String text);
  Future<void> pinChatMessage(AppUser u, String messageId, bool pin); // staff
  Future<void> deleteChatMessage(AppUser u, String messageId); // staff أو صاحب الرسالة
}
