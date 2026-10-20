/// إعدادات التطبيق.
class AppConfig {
  /// true = بيانات تجريبية محلية (DemoRepository). غيّرها إلى false بعد
  /// تشغيل الـ PHP API لاستخدام ApiRepository.
  static const bool useDemoData = true;

  /// عنوان مجلد الـ API على الاستضافة (عند الربط لاحقاً). مثال: https://example.com/api
  static const String apiBaseUrl = 'https://YOUR-DOMAIN.example/api';

  /// أنواع الدروس المحمية ضد تسجيل/تصوير الشاشة.
  static const Set<String> protectedLessonTypes = {'video', 'record'};

  static const String demoBannerText = 'وضع تجريبي — بيانات وهمية محلية، لا اتصال بأي خادم';
}
