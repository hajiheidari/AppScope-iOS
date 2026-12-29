# AppScope — Golden Leo Technology
## نسخه آزمایش فنی 0.1.0

هدف: آیا آیفون می‌تواند با رضایت کاربر صفحه App Library را اسکن کند و نام اپلیکیشن‌ها را از متن تصویری استخراج کند؟ این نسخه یک محصول نهایی نیست و هیچ اپ نصب‌شده‌ای را حذف یا تغییر نمی‌دهد.

### وضعیت واقعی تحویل
- سورس SwiftUI، پروژه Xcode، مسیر ScreenCaptureKit برای iOS 27 و مسیر سازگار با ReplayKit برای نسخه‌های قبل‌تر، OCR با Vision، فایل‌های امضا، و دسته‌بندی نمونه آماده شده‌اند.
- بررسی ساختار پروژه و فایل‌های تنظیمات در محیط Linux موفق بوده است؛ Xcode، SDK آیفون و دستگاه واقعی اینجا در دسترس نبوده‌اند. هیچ Build امضاشده یا IPA یا لینک TestFlight تولید نشده است.
- در آزمایش اول احتمال خطای کامپایل (به‌خصوص API جدید iOS 27) یا شکست OCR وجود دارد و باید روی Mac و آیفون رفع شود.
- نام AppScope و شناسه‌ها پیشنهادی هستند و در صورت اشغال بودن باید تغییر کنند.
- برنامه برای رابط انگلیسی App Library و آیفون در حالت عمودی طراحی شده و شناسایی همه نام‌ها تضمین نمی‌شود.
- بانک موضوعات داخلی و آفلاین است، مبتنی بر یک فهرست نمونه از برنامه‌های شناخته‌شده و نام‌های جایگزین؛ نه API فروشگاه یا AI واقعی. برنامه ناشناخته بدون حدس در Unclassified قرار می‌گیرد.

### مرحله ۱ — آماده‌سازی Xcode و Apple Developer
1. فایل ZIP را باز کنید و AppScope.xcodeproj را در Xcode باز کنید. برای مسیر مدرن از نسخه Xcode با SDK iOS 27 یا جدیدتر استفاده کنید. جهت آزمایش اول از نسخه‌ای استفاده کنید که با iOS دستگاه و الزامات فعلی App Store Connect سازگار باشد.
2. برای TestFlight به عضویت فعال Apple Developer Program، حساب App Store Connect و دسترسی مناسب نیاز دارید.
3. در Config/BuildSettings.xcconfig شناسه‌ها را در صورت نیاز به نام منحصربه‌فرد شرکت تغییر دهید:
   - App: com.goldenleo.appscope.poc
   - Extension: com.goldenleo.appscope.poc.broadcast
   - Group: group.com.goldenleo.appscope.poc
4. در Xcode، Signing & Capabilities را برای هر دو Target با نام‌های AppScope و AppScopeBroadcast باز کنید. Automatic Signing و همان Team را انتخاب کنید.
5. در Apple Developer > Certificates, Identifiers & Profiles > Identifiers ثبت App ID و App Group را انجام دهید؛ App Groups را برای هر دو App ID فعال کنید و گروه یکسان را تخصیص دهید. در Xcode نیز هر دو Target باید همان App Group را داشته باشند. مقادیر Info.plist و entitlements از فایل تنظیمات مشترک خوانده می‌شوند.
6. Xcode را روی یک آیفون واقعی (حداقل هدف iOS 16؛ سازگاری عملی باید تست شود) Run کنید. Simulator برای آزمون ضبط کل صفحه مناسب نیست.

### مرحله ۲ — انتشار خصوصی روی TestFlight
1. در App Store Connect > Apps یک اپ iOS جدید با همان Bundle ID اپ اصلی بسازید (SKU دلخواه مانند APPSCOPE-POC-001).
2. در Xcode scheme AppScope را انتخاب کنید و دستگاه Generic iOS / Any iOS Device را هدف قرار دهید.
3. Product > Archive؛ پس از موفقیت در Organizer، Distribute App را بزنید، روش App Store Connect/TestFlight Internal Only را انتخاب کنید و Build را Upload کنید.
4. بعد از پردازش اپل در App Store Connect > TestFlight > Internal Testing یک گروه ایجاد کنید. Build را اضافه کنید و ایمیل Apple Account خودتان را که کاربر App Store Connect است دعوت کنید.
5. در آیفون TestFlight را باز کنید، دعوت را قبول و نصب کنید. مراحل و تصمیم‌های مربوط به رمزنگاری یا حریم خصوصی و بررسی اپل را مطابق کاربرد واقعی پاسخ دهید. این اپ شبکه یا فایل ویدئو ذخیره نمی‌کند، اما ضبط کل صفحه حساس است.
6. اگر Mac ندارید، از Mac دسترسی‌دار یا CI دارای runner macOS و Xcode مناسب استفاده کنید؛ امضا و provisioning همچنان نیاز دارند. اطلاعات ورود و کلید خصوصی را در چت یا کد پروژه قرار ندهید.

### مرحله ۳ — آزمایش گوشی
- زبان iPhone را موقتاً English و جهت دستگاه را Portrait قرار دهید.
- AppScope را باز کنید. توضیح رضایت را بخوانید و Prepare scan را بزنید.
- روی iOS 27 با SDK مناسب Start screen scan را بزنید و در پنجره اپل Entire Display را انتخاب و تأیید کنید. در نسخه قدیمی‌تر روی آیکن Broadcast بزنید و Start Broadcast را تأیید کنید.
- به Home بروید و به آخرین صفحه (App Library) برسید. کادر App Library search را بزنید تا فهرست الفبایی باز شود.
- در فهرست بدون وارد کردن متن، حدود ۲ ثانیه روی هر صفحه مکث کنید و آرام اسکرول کنید. در این مدت سایر اپ‌ها یا پیام‌ها را باز نکنید.
- در حدود ۱ دقیقه اسکن را متوقف کنید: با کنترل سیستم/نوار قرمز و سپس بازگشت به AppScope؛ در مسیر مدرن دکمه Stop scan نیز وجود دارد.
- تعداد Found، Classified و List frames را مشاهده کنید. Share name list برای خروجی متنی دستی است. دکمه X تنها یک نتیجه OCR را از نمایش و خروجی پنهان می‌کند و به اپ واقعی دست نمی‌زند؛ Reset داده محلی را حذف می‌کند.
- محدودیت نرم‌افزاری دو دقیقه وجود دارد؛ در ReplayKit با دریافت نمونه بعدی اجرا می‌شود. همیشه دستی از کنترل سیستم توقف را تأیید کنید.

### موفقیت آزمایش
اولین تست را فقط روی ۲۰ تا ۳۰ اپ واقعی انجام دهید؛ نام‌هایی که واقعاً دیده‌اید با خروجی قیاس کنید. فرمول‌ها:
- Recall: تعداد اپ‌های درست شناسایی‌شده / تعداد واقعی اپ‌های دیده‌شده.
- Precision: تعداد نام‌های درست / تعداد کل نام‌های خروجی.
- هدف پیشنهادی برای تصمیم فاز بعد: Recall نزدیک به ۸۰٪ و Precision نزدیک به ۹۰٪ یا بالاتر در سه اسکن تکراری، سپس بهبود تا ۹۵٪. این اهداف هستند نه نتیجه اندازه‌گیری.
- اگر List frames صفر است طرح فهرست iOS با فیلتر آزمایشی سازگار نیست؛ اگر Sampled frames صفر است مسیر ضبط یا امضا باید بررسی شود.

منابع رسمی:
- https://developer.apple.com/documentation/screencapturekit/capturing-screen-content-on-ios
- https://developer.apple.com/documentation/screencapturekit/
- https://developer.apple.com/documentation/replaykit/rpsystembroadcastpickerview
- https://developer.apple.com/help/account/identifiers/register-an-app-group/
- https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/
- https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/
