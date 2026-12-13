# البناء — حرب الروايات (أندرويد + ويندوز)

المستودع: https://github.com/seemoova-source/rawi-game (public)

> ملاحظة: `game/index.html` هنا هو ملف درايف `الراوي.html` بعد تغيير اسم اللعبة إلى «حرب الروايات» (العنوان + شريط الرف). لو الملف الأصلي على درايف اتحدث، لازم يتطبق نفس تغيير الاسم عليه تاني.

## المصدر

`game/index.html` — ملف اللعبة الواحد (كل الصور والأصوات مدمجة، صفر طلبات شبكة).

> إصدار 1.1.0 فتح كل الروايات: لكل رواية بلَيت `${nid}_1` في `ASSETS.plates`، واسم بطلها في `HERO_NAMES`، وشخصياتها في `cast` جوه `NOVELS`. الفصول كلها متطابقة حرفيًا مع عناوين نص الرواية في `siraj-web/sarab/data/novels.js`.
هو نفسه الملف المعتمد من درايف: `الراوي.html`، id `1AKLsMM_Rwf7KFv-FsZe5QHMd3iaQ04Ey`، 8,867,387 بايت.
لو اللعبة اتحدثت: استبدل `game/index.html` فقط وأعد البناء.

## البناء التلقائي (المستخدم فعليًا)

كل push على `main` يشغّل `.github/workflows/build.yml`:

- **windows-latest**: `npm install` داخل `electron/` ثم `npx electron-builder --win portable --x64` → ملف exe واحد portable.
  بعدها `ci/windows-smoke.ps1` يشغّل الـexe فعليًا، يضغط على الغلاف ثم «ابدأ»، يجرّب التلات أزرار و Space/E، ويأخذ سكرين شوتس مقصوصة على مساحة التطبيق (مرة بمقاس الشاشة التلقائي، ومرة بنافذة 800×450).
- **ubuntu-latest**: `android/build_apk.sh` (aapt2 + javac + d8 + zipalign + apksigner، بدون Gradle)، ثم إيموليتور **API 34** (WebView 113) يشغّل التطبيق ويكمّل الرف → الفصول → اللعب، ويأخذ سكرين شوتس.
  تحديد مكان أزرار اللعبة آليًا عبر `ci/find_gold.py` (يدوّر على الأزرار الدهبية بشكل حبّة الدوا).

## البناء اليدوي

### أندرويد
```bash
export ANDROID_HOME=/path/to/android-sdk     # build-tools + platforms
export KEYSTORE_PATH=/path/to/rawi.jks
export KS_PASS=...        # كلمة سر المفتاح
export KS_ALIAS=rawi
bash android/build_apk.sh                     # الناتج: android/out/Harb-Al-Riwayat-<ver>-android.apk
```
المفتاح (keystore) لازم يفضل هو نفسه في كل تحديث، وإلا أندرويد هيرفض التحديث فوق النسخة المثبتة.
نسخة احتياطية منه في المستودع الخاص `seemoova-source/siraj-backup`، ونفس الملف موجود في أسرار المستودع:
`ANDROID_KEYSTORE_B64` (base64) و`ANDROID_KEYSTORE_PASS`.

### ويندوز
```bash
cd electron
npm install
npx electron-builder --win portable --x64 --publish never
# الناتج: electron/dist/Harb-Al-Riwayat-<ver>-win-x64.exe
```
النافذة بتظبط نفسها: 90% من مساحة الشاشة، 16:9، أقصى 1280×720، أدنى 640×360، في النص.
`RAWIVALLEY_WINDOW=800x450` بيجبر مقاس معين (لاختبار).

## ترقيم الإصدارات

ارفع الرقم في تلات أماكن: `electron/package.json` (`version`)، و`android/app/src/main/AndroidManifest.xml` (`versionCode` +1 و`versionName`)، واسم ملف الـAPK في `android/build_apk.sh`.

## فخاخ اتعلمناها

- **لا تختبر أندرويد على صورة قديمة.** Chrome/WebView 83 مابيدعمش `aspect-ratio` ولا `gap` في flex، واللعبة بتستخدم الاتنين، فالرف بيطلع أعمدة رفيعة. استخدم API 34 (WebView 113+).
- **مقاس WebView صفر**: لو الصفحة خلصت تحميل قبل ما النافذة تتقاس، ممكن الـWebView يطلع 0×0 (شاشة سودا). الكود بيعالجها: WebView جوه FrameLayout + إعادة تحميل مرة واحدة.
- **سكرين شوتس**: اقتصها على مساحة التطبيق (client area) وإلا هتظهر حاجات سطح المكتب.
- **التنبيه**: أول ملء شاشة على أندرويد 12+ بيظهر «Viewing full screen» مرة واحدة؛ في الاختبار بيتقفل بـ`adb shell settings put secure immersive_mode_confirmations confirmed`.


## زر «اقترح فكرة» (1.1.1)

- الزر في `#s-shelf` جوه `.topbar` (`.ideabtn#ideaBtn`)، والفورم في `.ov#ovIdea` جوه نفس الشاشة.
- الإرسال عبر Web3Forms (`https://api.web3forms.com/submit`) بمفتاح عام (`AK` جوه سكريبت الفكرة) — المفتاح ده key عام مخصص للاستخدام في كود العميل، مش سر، ومفيش أي بريد أو كلمة سر في الريبو.
- الطابور: كل اقتراح بيتحفظ في `localStorage` تحت `rawi_ideas_v1` **قبل** أي محاولة إرسال. المحاولة بتحصل عند الإرسال، وعند رجوع النت (`online`)، وكل 25 ثانية، وعند رجوع التطبيق للمقدمة. الفشل بيزوّد `tries` وبيأجّل المحاولة (20 ثانية ×2 لحد 5 دقايق). الاقتراح مابيتشالش من الطابور غير لما السيرفر يرجّع `success: true`.
- الأندرويد محتاج `<uses-permission android:name="android.permission.INTERNET" />` في `AndroidManifest.xml` (اتضافت في 1.1.1) — من غيرها الـWebView مش بيقدر يبعت.
- اختبار الآلة: `ci/android-flow.sh` بيفتح الفورم من زر «اقترح فكرة»، بيكتب اقتراح، بيبعت، وبيصوّر النتيجة (`android_6..9_idea_*.png`) — والأهم إن الرسالة بتتوصل فعلاً على بريد صاحب اللعبة.
