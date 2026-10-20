enum UserRole { admin, teacher, student }

UserRole roleFromString(String s) =>
    UserRole.values.firstWhere((r) => r.name == s, orElse: () => UserRole.student);

String roleLabel(UserRole r) {
  switch (r) {
    case UserRole.admin:
      return 'أدمن';
    case UserRole.teacher:
      return 'مدرّس';
    case UserRole.student:
      return 'طالب';
  }
}

class AppUser {
  final String id;
  final String username;
  final String name;
  final String email;
  final UserRole role;
  const AppUser({
    required this.id,
    required this.username,
    required this.name,
    required this.role,
    this.email = '',
  });
  bool get isAdmin => role == UserRole.admin;
  bool get isTeacher => role == UserRole.teacher;
  bool get isStudent => role == UserRole.student;
  bool get isStaff => isAdmin || isTeacher;

  AppUser copyWith({String? name, String? email}) => AppUser(
      id: id, username: username, role: role, name: name ?? this.name, email: email ?? this.email);
}

class LearningPath {
  final String id;
  final String title;
  final String description;
  const LearningPath({required this.id, required this.title, this.description = ''});
}

class Course {
  final String id;
  final String title;
  final String category;
  final String description;
  final String instructor;
  final String duration;
  final String? pathId;
  final int colorIndex;
  const Course({
    required this.id,
    required this.title,
    this.category = 'عام',
    this.description = '',
    this.instructor = '',
    this.duration = '',
    this.pathId,
    this.colorIndex = 0,
  });
}

enum LessonType { video, record, pdf, image, file }

class Lesson {
  final String id;
  final String courseId;
  final String title;
  final LessonType type;
  final String duration;
  /// مسار أصل محلي (للديمو) أو رابط https (عند الربط مع الـ API).
  final String? source;
  final int position;
  const Lesson({
    required this.id,
    required this.courseId,
    required this.title,
    required this.type,
    this.duration = '',
    this.source,
    this.position = 0,
  });
  bool get isMedia => type == LessonType.video || type == LessonType.record;
}

enum QuestionType { mcq, essay }

class Quiz {
  final String id;
  final String courseId;
  final String title;
  final String description;
  final int durationMinutes;
  const Quiz({
    required this.id,
    required this.courseId,
    required this.title,
    this.description = '',
    this.durationMinutes = 10,
  });
}

class QuizQuestion {
  final String id;
  final String quizId;
  final String text;
  final QuestionType type;
  final List<String> options;
  /// الإجابة الصحيحة — يُرجعها المستودع للمدرّس/الأدمن فقط، وتكون null للطالب.
  final int? correctIndex;
  final int points;
  const QuizQuestion({
    required this.id,
    required this.quizId,
    required this.text,
    required this.type,
    this.options = const [],
    this.correctIndex,
    this.points = 1,
  });
  QuizQuestion hideAnswer() => QuizQuestion(
      id: id, quizId: quizId, text: text, type: type, options: options, points: points);
}

enum GradingStatus { none, pending, graded }

class QuizAttempt {
  final String id;
  final String quizId;
  final String userId;
  final Map<String, String> answers; // questionId -> optionIndex أو نص مقالي
  final int score;
  final int maxScore;
  final GradingStatus grading;
  final Map<String, int> essayGrades;
  final DateTime submittedAt;
  const QuizAttempt({
    required this.id,
    required this.quizId,
    required this.userId,
    required this.answers,
    required this.score,
    required this.maxScore,
    required this.grading,
    required this.essayGrades,
    required this.submittedAt,
  });
}

class AppNotification {
  final String id;
  final String? userId; // null = للجميع
  final String title;
  final String body;
  final DateTime createdAt;
  final bool read;
  const AppNotification({
    required this.id,
    this.userId,
    required this.title,
    required this.body,
    required this.createdAt,
    this.read = false,
  });
  AppNotification asRead() => AppNotification(
      id: id, userId: userId, title: title, body: body, createdAt: createdAt, read: true);
}

class LiveStream {
  final String id;
  final String title;
  final String? courseId;
  final String url;
  final bool active;
  const LiveStream({required this.id, required this.title, this.courseId, required this.url, this.active = true});
}

class ChatMessage {
  final String id;
  final String courseId;
  final String userId;
  final String userName;
  final UserRole userRole;
  final String text;
  final bool pinned;
  final DateTime createdAt;
  const ChatMessage({
    required this.id,
    required this.courseId,
    required this.userId,
    required this.userName,
    required this.userRole,
    required this.text,
    this.pinned = false,
    required this.createdAt,
  });
  ChatMessage withPinned(bool p) => ChatMessage(
      id: id, courseId: courseId, userId: userId, userName: userName, userRole: userRole,
      text: text, pinned: p, createdAt: createdAt);
}

class RegistrationRequest {
  final String id;
  final String name;
  final String username;
  final String email;
  final String phone;
  final UserRole requestedRole;
  final DateTime createdAt;
  const RegistrationRequest({
    required this.id,
    required this.name,
    required this.username,
    this.email = '',
    this.phone = '',
    required this.requestedRole,
    required this.createdAt,
  });
}

class PermissionDenied implements Exception {
  final String message;
  const PermissionDenied([this.message = 'غير مصرح لك بهذا الإجراء']);
  @override
  String toString() => message;
}

class AppError implements Exception {
  final String message;
  const AppError(this.message);
  @override
  String toString() => message;
}
