# تجربة DopaGuard على موبايل حقيقي

## 1. شغّل السيرفر + الـ tunnel
```bash
cd ..\Backend
.venv\Scripts\uvicorn app.main:app --host 0.0.0.0 --port 8000
```
في terminal تاني، شغّل tunnel بـ URL **ثابت** (الـ app بيحفظ الـ URL):
- ngrok (free static domain): `ngrok http --url=<your-name>.ngrok-free.app 8000`
- أو cloudflared بـ named tunnel. الـ quick tunnel بيغيّر الـ URL كل مرة، فمينفعش.

اتأكد إن `https://<domain>/api/v1/health` بيرجّع `{"status":"ok"}`.

## 2. ابني الـ APK على الـ URL ده
```bash
flutter build apk --release --dart-define=API_URL=https://<domain>/api/v1
```
الملف هيبقى في `build\app\outputs\flutter-apk\app-release.apk`. ولو الـ URL اتغير بعدين، تقدر تغيّره من جوه الـ app: Settings → Server URL، وبعدها تقفل الـ app وتفتحه تاني.

## 3. أول تشغيل
1. Welcome → Consent → Agree.
2. Permissions: فعّل الـ 5. لو الـ Accessibility رمادي، دوس **App info**، وبعدين ⋮، واختار **Allow restricted settings**. على Huawei و Xiaomi كمان: Autostart ON، و Battery No restrictions.
3. اختار الـ apps اللي عايز تحددها، ومواعيد الصحيان والنوم، ودوس Finish.
4. هتظهر notification ثابتة "DopaGuard is on"، وده معناه إن التتبع شغال.

## 4. تتأكد إزاي إنه شغال
- على السيرفر: افتح `/docs` وجرب `GET /dashboard` بالـ `X-Device-Id`، أو شغّل `scripts\export.py` وشوف `phone_sessions.csv`. لازم كل screen session يكون ليها `p_rabbit_hole` من الموديل.
- الـ Home بيبيّن Focus Score حقيقي، ومكتوب تحته "Estimated by: ML model".
- لو مفيش داتا وصلت: اتأكد إن الـ Server URL صح في الـ Settings، وإن الـ notification "DopaGuard is on" موجودة.

## 5. السيناريوهات (ملف 07، M1–M8)
| # | تعمل إيه | المتوقع |
|---|---|---|
| M1 | Install جديد + onboarding | الـ device اتسجل، والـ Home عليه banner "day 1 of 3" |
| M2 | **من اليوم الرابع:** الصبح تفتح app محدد | تظهر شاشة "Good morning ☀️ — add 3 tasks" |
| M3 | تضيف 3 tasks | الـ app يفتح عادي |
| M4 | Smart order والسيرفر شغال | يظهر Preview، ولما تدوس Apply المواعيد تتحفظ |
| M5 | Smart order والسيرفر مقفول | الزرار يبقى disabled ومفيش crash |
| M6 | توصل للـ limit | شاشة الـ limit تظهر وفيها الـ survey |
| M6b | ماتوصلش للـ limit | notification الساعة 9:30 بالليل |
| M7 | "I need it now" | countdown 30 ثانية، وبعدها الـ app يفتح 10 دقايق |
| M8 | تقفل السيرفر يوم كامل وترجع تشغله | الداتا تتبعت لوحدها في أول sync |

> الـ locks مش بتشتغل في أول 3 أيام (baseline)، وده حسب التصميم.
