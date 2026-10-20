# ربط التطبيق بواجهة PHP (لاحقاً)

كل منطق التطبيق يمرّ عبر `Repository` (`lib/data/repository.dart`). للربط: أكمل `ApiRepository` ثم اجعل `AppConfig.useDemoData = false`.
عقد الاستجابة في الخادم: `{ "data": ..., "error": null | {"message": "..."} }` والمصادقة بالهيدر `Authorization: Bearer <access_token>`.

| دالة Repository | ملف/عملية في الـ API الأصلي | الحالة |
|---|---|---|
| `login` | `auth.php?action=login` {login,password} ← `data.session.access_token` + `data.user` | ✅ منفّذة (لم تُختبر على خادم) |
| `logout` / `session` | `auth.php?action=logout` / `action=session` | ⏳ |
| `submitRegistration` | `auth.php?action=register` {name,username,email,phone,password,requested_role} | ⏳ |
| `isSessionActive` / الجلسة الواحدة | `rpc.php` عمليتا `claim_device_session` و`is_my_session_active` (+ هيدر `x-device-session`) | ⏳ |
| `catalog/myCourses/paths/lessons` | `query.php` {table: courses/learning_paths/lessons, method:'select', filters, order} | ⏳ |
| `setLessonCompleted` / `completedLessons` | `lesson_completion.php` {lesson_id, completed} | ⏳ |
| `saveCourse/deleteCourse/savePath/deletePath` | `query.php` insert/update/delete (أدمن فقط على الخادم) | ⏳ |
| `addLesson/deleteLesson` + الرفع | `upload_lesson.php` ثم `query.php` على `lessons` | ⏳ |
| فتح الفيديو/الملف | `signed_url.php` {path} ← رابط/تذكرة ← `lesson_file.php` (يدعم HTTP Range) — **مرّر الرابط الموقّع إلى `Lesson.source`** | ⏳ |
| `quizzes/questions/saveQuiz/saveQuestion` | `query.php` على `quizzes` و`quiz_questions_public` (للطالب بلا الإجابات) | ⏳ |
| `submitQuiz` | `rpc.php`: `start_quiz_attempt` → `save_quiz_progress` → `submit_quiz_attempt` (الموعد النهائي يفرضه الخادم) | ⏳ |
| `gradeEssays` | `rpc.php`: `grade_quiz_essays` | ⏳ |
| `students/createStudent/setEnrollment` | `query.php` (profiles/enrollments) و`admin_users.php?action=create` | ⏳ |
| `createTeacher/teachers/setTeacherCourse` | `admin_users.php`: `create`, `list_teacher_assignments`, `set_teacher_courses` | ⏳ |
| `registrationRequests/resolveRegistration` | `admin_users.php?action=review_registration` | ⏳ |
| `notifications/markNotificationRead` | `query.php` على `notifications` و`notification_dismissals` | ⏳ |
| `liveStreams/startLive/stopLive` | `query.php` على `live_streams` + `teacher.php?action=notify_course` | ⏳ |
| الدردشة | `chat.php`: `list_chats`, `get_chat`, `send_message`, `delete_message`, `pin_message`/`unpin_message`, `toggle_chat` (+ `chat_upload.php` للمرفقات) | ⏳ |

ملاحظات:
- الخادم هو مصدر الحقيقة للصلاحيات؛ طبقة التطبيق تعكسها للواجهة فقط.
- استخدم HTTPS فقط (`usesCleartextTraffic=false` في الـ Manifest).
- خزّن `access_token` في `flutter_secure_storage` عند الإنتاج (التطبيق التجريبي لا يحفظ الجلسة).
- قد تحتاج تعديل `lesson_file.php` ليقبل التذكرة من تطبيق أصلي (لا كوكيز)؛ لم أختبر ذلك.
- الاستضافة الحالية منتهية، لذلك لم يُجرَّب أي اتصال فعلي.
