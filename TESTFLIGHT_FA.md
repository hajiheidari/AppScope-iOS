# انتشار آزمایشی خصوصی AppScope بدون Mac شخصی

## ۱. ثبت شناسه‌ها
حساب Apple Developer فعال و دسترسی Account Holder یا Admin لازم است. وارد
https://developer.apple.com/account/resources/identifiers/list
شوید. در صورت اشغال بودن شناسه‌ها، قبل از ثبت بگویید تا Config/BuildSettings.xcconfig اصلاح شود.

سه شناسه مورد نیاز:
- App ID اصلی (Explicit): `com.goldenleo.appscope.poc`
- App ID افزونه Broadcast (Explicit): `com.goldenleo.appscope.poc.broadcast`
- App Group: `group.com.goldenleo.appscope.poc`

برای هر دو App ID در Capabilities، App Groups را فعال و همان گروه را Configure/Assign کنید. ثبت گروه به تنهایی کافی نیست.
راهنمای اپل: https://developer.apple.com/help/account/identifiers/enable-app-capabilities/

## ۲. ثبت اپ در App Store Connect
https://appstoreconnect.apple.com/apps
روی + > New App بزنید:
- Platform: iOS
- Name: AppScope (اگر اشغال است، نام آزمایشی دیگری مانند AppScope Golden Leo)
- Primary Language: English (U.S.)
- Bundle ID: com.goldenleo.appscope.poc
- SKU: APPSCOPE-POC-001

## ۳. تنظیم امن امضا
Team ID را از بخش Membership details در Apple Developer پیدا کنید.
در https://appstoreconnect.apple.com/access/integrations/api
Users and Access > Integrations > App Store Connect API > Team Keys
از یک Team API key با حداقل دسترسی لازم برای provisioning، cloud signing و upload استفاده کنید. نقش App Manager را ابتدا امتحان کنید؛ اگر اپل دسترسی provisioning را محدود کند، پیش از تغییر سطح دسترسی خطای واقعی را بررسی می‌کنیم. Team key ممکن است به همه اپ‌های حساب با توجه به نقش خود دسترسی داشته باشد. کلید مخصوص این آزمایش باشد و پس از اتمام در صورت عدم نیاز revoke شود.

فایل .p8 تنها یک بار قابل دریافت است. آن را به پروژه، کامنت GitHub یا چت اضافه نکنید.
در https://github.com/hajiheidari/AppScope-iOS/settings/secrets/actions
چهار Repository secret بسازید:

| نام Secret | مقدار |
| --- | --- |
| APPLE_TEAM_ID | Team ID ده کاراکتری حساب توسعه‌دهنده |
| ASC_KEY_ID | Key ID |
| ASC_ISSUER_ID | Issuer ID |
| ASC_PRIVATE_KEY | کل محتوای فایل .p8 شامل BEGIN و END |

هیچ یک از مقادیر را در پیام نفرستید. GitHub Secrets مستقیماً در محیط اجرا تزریق می‌شوند.

## ۴. اجرا بعد از تأیید بیلد بدون امضا
https://github.com/hajiheidari/AppScope-iOS/actions/workflows/testflight.yml
Workflow با نام TestFlight - signed internal build را انتخاب کنید.
Run workflow، شاخه main و گزینه confirm_upload را فعال کنید و سپس Run workflow را بزنید.
Workflow فقط در اجرای دستی و پس از تأیید کار می‌کند، خودکار به اپل چیزی نمی‌فرستد.
هزینه زمان اجرا تابع سهمیه و تنظیمات billing حساب GitHub است.
این مسیر امضای خودکار Xcode و cloud signing اپل را امتحان می‌کند؛ نتیجه تا اجرای واقعی تضمین نیست. ممکن است نیاز به اصلاح signing/provisioning/certificate با توجه به خطای اپل باشد.

## ۵. نصب روی گوشی
پس از پردازش موفق Build در App Store Connect > Apps > AppScope > TestFlight:
- Internal Testing > + یک گروه مثلاً Golden Leo Internal ایجاد کنید.
- Build را به گروه اضافه کنید.
- کاربر خودتان را در Internal testers اضافه کنید.
- در آیفون با TestFlight دعوت را باز کنید و Install بزنید.

نحوه پاسخ به پرسش‌های حریم خصوصی/رمزنگاری و هر بررسی احتمالی اپل باید براساس رفتار واقعی برنامه باشد. هرگز ادعا نکنید انتشار انجام شده مگر اینکه اپل بیلد را پذیرفته و نمایش دهد.
