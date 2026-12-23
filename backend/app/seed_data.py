"""Default catalog seed for Billal Store (tea, cigarettes, bidi, pan, biscuits, snacks)."""

from __future__ import annotations

DEFAULT_PRODUCTS: list[dict[str, object]] = [
    # চা ও পানীয় (Tea & Drinks)
    {"name": "লাল চা", "category": "চা", "subcategory": "গরম চা", "price": 10.0, "unit": "কাপ"},
    {"name": "দুধ চা", "category": "চা", "subcategory": "গরম চা", "price": 15.0, "unit": "কাপ"},
    {"name": "আদা চা", "category": "চা", "subcategory": "স্পেশাল চা", "price": 12.0, "unit": "কাপ"},
    {"name": "লেবু চা", "category": "চা", "subcategory": "স্পেশাল চা", "price": 12.0, "unit": "কাপ"},
    {"name": "মালাই চা", "category": "চা", "subcategory": "স্পেশাল চা", "price": 25.0, "unit": "কাপ"},
    {"name": "কফি", "category": "চা", "subcategory": "কফি ও ঠান্ডা", "price": 25.0, "unit": "কাপ"},
    {"name": "পানি (৫০০ মিলি)", "category": "চা", "subcategory": "কফি ও ঠান্ডা", "price": 20.0, "unit": "বোতল"},

    # সিগারেট ও বিড়ি — একাধিক ক্যাটাগরি (Cigarette & Bidi Categories)
    {"name": "বেনসন এন্ড হেজেস", "category": "সিগারেট", "subcategory": "প্রিমিয়াম", "price": 18.0, "unit": "শলাকা"},
    {"name": "বেনসন (প্যাকেট)", "category": "সিগারেট", "subcategory": "প্রিমিয়াম", "price": 360.0, "unit": "প্যাকেট"},
    {"name": "মার্লবোরো গোল্ড", "category": "সিগারেট", "subcategory": "প্রিমিয়াম", "price": 18.0, "unit": "শলাকা"},
    {"name": "গোল্ডলিফ", "category": "সিগারেট", "subcategory": "মিডিয়াম", "price": 13.0, "unit": "শলাকা"},
    {"name": "গোল্ডলিফ (প্যাকেট)", "category": "সিগারেট", "subcategory": "মিডিয়াম", "price": 260.0, "unit": "প্যাকেট"},
    {"name": "জন প্লেয়ার", "category": "সিগারেট", "subcategory": "মিডিয়াম", "price": 12.0, "unit": "শলাকা"},
    {"name": "নেভি", "category": "সিগারেট", "subcategory": "মিডিয়াম", "price": 10.0, "unit": "শলাকা"},
    {"name": "ডার্বি", "category": "সিগারেট", "subcategory": "বাজেট", "price": 7.0, "unit": "শলাকা"},
    {"name": "পাইলট", "category": "সিগারেট", "subcategory": "বাজেট", "price": 7.0, "unit": "শলাকা"},
    {"name": "হলিউড", "category": "সিগারেট", "subcategory": "বাজেট", "price": 7.0, "unit": "শলাকা"},
    {"name": "রয়্যাল", "category": "সিগারেট", "subcategory": "বাজেট", "price": 6.0, "unit": "শলাকা"},
    {"name": "শেখ", "category": "সিগারেট", "subcategory": "বাজেট", "price": 6.0, "unit": "শলাকা"},
    {"name": "আকিজ বিড়ি (প্যাকেট)", "category": "সিগারেট", "subcategory": "বিড়ি", "price": 25.0, "unit": "প্যাকেট"},
    {"name": "আকিজ বিড়ি (খুচরা)", "category": "সিগারেট", "subcategory": "বিড়ি", "price": 2.0, "unit": "শলাকা"},
    {"name": "আবুল বিড়ি (প্যাকেট)", "category": "সিগারেট", "subcategory": "বিড়ি", "price": 20.0, "unit": "প্যাকেট"},

    # পান ও সুপারি (Pan & Betel)
    {"name": "মিষ্টি পান", "category": "পান", "subcategory": "স্পেশাল পান", "price": 15.0, "unit": "খিলি"},
    {"name": "জর্দা পান", "category": "পান", "subcategory": "জর্দা পান", "price": 15.0, "unit": "খিলি"},
    {"name": "সাধারণ পান", "category": "পান", "subcategory": "সাদা পান", "price": 10.0, "unit": "খিলি"},
    {"name": "বাবা জর্দা পান", "category": "পান", "subcategory": "জর্দা পান", "price": 20.0, "unit": "খিলি"},

    # বিস্কুট — একাধিক ক্যাটাগরি (Biscuit Categories)
    {"name": "ওরিও ক্রিম", "category": "বিস্কুট", "subcategory": "ক্রিম বিস্কুট", "price": 20.0, "unit": "প্যাক"},
    {"name": "লেক্সাস ক্রিম", "category": "বিস্কুট", "subcategory": "ক্রিম বিস্কুট", "price": 15.0, "unit": "প্যাক"},
    {"name": "স্ট্রবেরি ক্রিম", "category": "বিস্কুট", "subcategory": "ক্রিম বিস্কুট", "price": 10.0, "unit": "প্যাক"},
    {"name": "চকলেট ক্রিম", "category": "বিস্কুট", "subcategory": "ক্রিম বিস্কুট", "price": 10.0, "unit": "প্যাক"},
    {"name": "প্রাণ টোস্ট", "category": "বিস্কুট", "subcategory": "টোস্ট ও নোনতা", "price": 15.0, "unit": "প্যাক"},
    {"name": "স্পেশাল টোস্ট (খুচরা)", "category": "বিস্কুট", "subcategory": "টোস্ট ও নোনতা", "price": 5.0, "unit": "পিস"},
    {"name": "পটেটো ক্র্যাকার্স", "category": "বিস্কুট", "subcategory": "টোস্ট ও নোনতা", "price": 15.0, "unit": "প্যাক"},
    {"name": "নোনতা বিস্কুট", "category": "বিস্কুট", "subcategory": "টোস্ট ও নোনতা", "price": 10.0, "unit": "প্যাক"},
    {"name": "এনার্জি প্লাস", "category": "বিস্কুট", "subcategory": "মিষ্টি বিস্কুট", "price": 10.0, "unit": "প্যাক"},
    {"name": "মিল্ক বিস্কুট", "category": "বিস্কুট", "subcategory": "মিষ্টি বিস্কুট", "price": 10.0, "unit": "প্যাক"},
    {"name": "ডাইজেস্টিভ বিস্কুট", "category": "বিস্কুট", "subcategory": "মিষ্টি বিস্কুট", "price": 20.0, "unit": "প্যাক"},
    {"name": "বাটার বিস্কুট", "category": "বিস্কুট", "subcategory": "ড্রাই কেক ও বাটার", "price": 15.0, "unit": "প্যাক"},
    {"name": "ড্রাই কেক", "category": "বিস্কুট", "subcategory": "ড্রাই কেক ও বাটার", "price": 15.0, "unit": "প্যাক"},

    # অন্যান্য নাস্তা (Snacks & Others)
    {"name": "বনরুটি", "category": "অন্যান্য", "subcategory": "নাস্তা", "price": 15.0, "unit": "পিস"},
    {"name": "ডিম কেক", "category": "অন্যান্য", "subcategory": "নাস্তা", "price": 20.0, "unit": "পিস"},
    {"name": "চানাচুর", "category": "অন্যান্য", "subcategory": "নাস্তা", "price": 10.0, "unit": "প্যাক"},
    {"name": "চিপস", "category": "অন্যান্য", "subcategory": "নাস্তা", "price": 15.0, "unit": "প্যাক"},
    {"name": "লাইটার", "category": "অন্যান্য", "subcategory": "অন্যান্য", "price": 20.0, "unit": "পিস"},
    {"name": "দেশলাই", "category": "অন্যান্য", "subcategory": "অন্যান্য", "price": 5.0, "unit": "বক্স"},
]
