import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config.dart';
import '../models/models.dart';
import 'repository.dart';

/// هيكل الربط مع واجهة PHP الأصلية (غير مفعّل افتراضياً).
///
/// ما تم تنفيذه هنا فعلاً: تسجيل الدخول عبر `api/auth.php?action=login`
/// (يطابق عقد الاستجابة {data, error} الموجود في api/helpers.php).
/// باقي الدوال تُرمى منها AppError حتى تُربط — الجدول الكامل للتعيين بين
/// دوال Repository وملفات الـ API موجود في docs/API_INTEGRATION_AR.md.
///
/// لم يُختبر هذا الصنف على خادم حقيقي لأن الاستضافة منتهية.
class ApiRepository implements Repository {
  final String baseUrl;
  String? _token;
  ApiRepository({this.baseUrl = AppConfig.apiBaseUrl});

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  @override
  Future<AppUser> login(String login, String password, String deviceId) async {
    final res = await http.post(Uri.parse('$baseUrl/auth.php?action=login'),
        headers: _headers, body: jsonEncode({'login': login, 'password': password}));
    final body = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (body['error'] != null) throw AppError(body['error']['message'].toString());
    final data = body['data'] as Map<String, dynamic>;
    _token = (data['session'] as Map)['access_token'] as String;
    final u = data['user'] as Map<String, dynamic>;
    return AppUser(
      id: u['id'].toString(),
      username: (u['username'] ?? '').toString(),
      name: (u['name'] ?? '').toString(),
      email: (u['email'] ?? '').toString(),
      role: roleFromString((u['role'] ?? 'student').toString()),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw AppError(
      'الدالة ${invocation.memberName} غير مربوطة بعد بالـ API — راجع docs/API_INTEGRATION_AR.md');
}
