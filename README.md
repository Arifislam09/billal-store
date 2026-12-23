# বিল্লাল স্টোর (Billal Store) — বাকির খাতা অ্যান্ড্রয়েড অ্যাপ ও ক্লাউড সার্ভার

চা, বিড়ি, সিগারেট, পান ও বিস্কুটের দোকানের দ্রুত বাকি হিসাব রাখার জন্য তৈরি সম্পূর্ণ **Flutter Android অ্যাপ** এবং **FastAPI + SQLite ক্লাউড ব্যাকএন্ড**।

## প্রধান ফিচারসমূহ
1. **মোবাইল নম্বর দিয়ে লগইন**: OTP যাচাইয়ের মাধ্যমে দোকানদারের মোবাইল নম্বর দিয়ে লগইন।
2. **এক চাপে বাকির খাতায় তোলা (One-Tap Baki)**: কাস্টমার বাছাই করে পণ্যে একবার চাপ দিলেই সাথে সাথে কাস্টমারের বাকির খাতায় দাম ও পরিমাণ উঠে যায় (ভুল হলে Undo বাটন এবং চেপে ধরে পরিমাণ বাছাই সুবিধা)।
3. **পণ্য ও মূল্য তালিকা (অনেক ক্যাটাগরি সহ)**:
   - **চা**: গরম চা, স্পেশাল চা, কফি ও ঠান্ডা
   - **সিগারেট**: প্রিমিয়াম (বেনসন, মার্লবোরো), মিডিয়াম (গোল্ডলিফ, জন প্লেয়ার, নেভি), বাজেট (ডার্বি, পাইলট, হলিউড, রয়্যাল, শেখ), বিড়ি (আকিজ, আবুল)
   - **পান**: মিষ্টি পান, জর্দা পান, সাধারণ পান
   - **বিস্কুট**: ক্রিম বিস্কুট, টোস্ট ও নোনতা, মিষ্টি বিস্কুট, ড্রাই কেক ও বাটার
   - **অন্যান্য**: নাস্তা ও আনুষঙ্গিক
4. **কাস্টমার তালিকা ও লেজার**: কাস্টমার যোগ/খোঁজা, মোট বাকি, টাকা জমা নেওয়া, এবং সম্পূর্ণ লেনদেনের ইতিহাস।
5. **WhatsApp ও SMS-এ তাগাদা**: কাস্টমারের নাম ও মোট বাকি টাকার হিসাবসহ বাংলায় তৈরি মেসেজ এক ক্লিকে WhatsApp বা SMS-এ পাঠানো।
6. **ক্লাউড ও অফলাইন স্টোরেজ**: FastAPI ক্লাউড সার্ভারে সব তথ্য সংরক্ষণ হয়, পাশাপাশি সার্ভার ছাড়া ব্যবহারের জন্য অফলাইন/লোকাল মোডও আছে।

---

## ১. ক্লাউড ব্যাকএন্ড চালানো (`backend/`)

```powershell
cd "F:\NOC Monitoring\billal-store\backend"
# ভার্চুয়াল এনভায়রনমেন্ট বা Python দিয়ে:
"F:\NOC Monitoring\.venv\Scripts\python.exe" -m uvicorn app.main:app --host 0.0.0.0 --port 8000
```

টেস্ট চালানোর জন্য:
```powershell
"F:\NOC Monitoring\.venv\Scripts\python.exe" -m pytest "F:\NOC Monitoring\billal-store\backend\tests" -v
```

ক্লাউডে হোস্ট করতে চাইলে `backend/Dockerfile` ব্যবহার করে Render, Railway বা যেকোনো VPS-এ ডিপ্লয় করতে পারবেন।

---

## ২. Flutter Android APK তৈরি করা (`mobile_app/`)

যেহেতু এই কম্পিউটারে এখন Flutter ও Android SDK ইনস্টল নেই, দুটি উপায়ে APK বানাতে পারবেন:

### উপায় ক — GitHub Actions দিয়ে (সবচেয়ে সহজ, কোনো SDK ইনস্টল ছাড়াই)
1. `F:\NOC Monitoring\billal-store` ফোল্ডারটি আপনার GitHub রিপোজিটরিতে পুশ করুন।
2. `.github/workflows/build-apk.yml` স্বয়ংক্রিয়ভাবে চলবে এবং `billal-store-apk` নামে রেডি `.apk` ডাউনলোড লিংক দেবে।

### উপায় খ — নিজের কম্পিউটারে Flutter ও Android Studio ইনস্টল করে
```powershell
cd "F:\NOC Monitoring\billal-store\mobile_app"
flutter create . --org com.billalstore --project-name billal_store --platforms android
flutter pub get
flutter build apk --release
```
তৈরি হওয়া APK পাবেন: `mobile_app\build\app\outputs\flutter-apk\app-release.apk`
