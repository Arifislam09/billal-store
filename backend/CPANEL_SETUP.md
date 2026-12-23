# cPanel (Python Selector) হোস্টিং গাইড — বিল্লাল স্টোর

আপনার cPanel-এ যেহেতু **Python** (`+ CREATE APPLICATION`) সুবিধা আছে, তাই খুব সহজেই নিজের ডোমেইন বা সাবডোমেইনে হোস্ট করতে পারবেন।

## ধাপ ১: সাবডোমেইন তৈরি (প্রস্তাবিত)
1. cPanel -> **Domains** -> **Create A New Domain** থেকে একটি সাবডোমেইন বানান (যেমন: `billal.geecbd.com`)।

## ধাপ ২: ফাইল আপলোড
1. cPanel -> **File Manager**-এ গিয়ে হোম ডিরেক্টরির ভেতরে `billal_api` নামে একটি ফোল্ডার তৈরি করুন (অথবা GitHub থেকে `billal-store` ক্লোন করে `backend` ফোল্ডার ব্যবহার করুন)।
2. `backend/` ফোল্ডারের সব ফাইল (`app/`, `passenger_wsgi.py`, `requirements-cpanel.txt`, `.env.example`) ওই `billal_api` ফোল্ডারে আপলোড করুন।
3. `.env.example` কপি করে `.env` নামে সেভ করুন এবং `SECRET_KEY` বদলে নিন।

## ধাপ ৩: Python Application তৈরি (`+ CREATE APPLICATION`)
1. cPanel -> **Setup Python App** -> **+ CREATE APPLICATION** চাপুন।
2. নিচের তথ্যগুলো দিন:
   - **Python version**: `3.11` বা `3.12` (সবচেয়ে বড় যেটি আছে)
   - **Application root**: `billal_api`
   - **Application URL**: `billal.geecbd.com`
   - **Application startup file**: `passenger_wsgi.py`
   - **Application Entry point**: `application`
3. উপরে **CREATE** বাটনে চাপ দিন।

## ধাপ ৪: প্যাকেজ ইনস্টল ও চালু
1. তৈরি হওয়ার পর নিচে **Configuration files** সেকশনে লিখুন `requirements-cpanel.txt` -> **Add** চাপুন।
2. এরপর **Run Pip Install** বাটনে চাপুন ও `requirements-cpanel.txt` সিলেক্ট করুন।
3. ইনস্টল শেষ হলে উপরে **RESTART** বাটনে চাপ দিন।
4. ব্রাউজারে `https://billal.geecbd.com` খুললেই **বিল্লাল স্টোর** চালু হয়ে যাবে!
5. এই একই `https://billal.geecbd.com` লিংক ফোনের **Android APK**-এর **"ক্লাউড সার্ভার URL"** ঘরে বসিয়ে দিলেই ক্লাউডে সব ডেটা সেভ হবে।
