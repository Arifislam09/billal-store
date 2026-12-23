"""Default catalog seed for Billal Store (tea, cigarettes, bidi, pan, biscuits, snacks)."""

from __future__ import annotations

DEFAULT_PRODUCTS: list[dict[str, object]] = [
    # চা ও পানীয় (Tea & Drinks)
    {"name": "লাল চা", "category": "চা", "subcategory": "গরম চা", "price": 10.0, "unit": "কাপ", "image_key": "tea_red"},
    {"name": "দুধ চা", "category": "চা", "subcategory": "গরম চা", "price": 15.0, "unit": "কাপ", "image_key": "tea_milk"},
    {"name": "আদা চা", "category": "চা", "subcategory": "স্পেশাল চা", "price": 12.0, "unit": "কাপ", "image_key": "tea_ginger"},
    {"name": "লেবু চা", "category": "চা", "subcategory": "স্পেশাল চা", "price": 12.0, "unit": "কাপ", "image_key": "tea_lemon"},
    {"name": "মালাই চা", "category": "চা", "subcategory": "স্পেশাল চা", "price": 25.0, "unit": "কাপ", "image_key": "tea_malai"},
    {"name": "কফি", "category": "চা", "subcategory": "কফি ও ঠান্ডা", "price": 25.0, "unit": "কাপ", "image_key": "coffee"},
    {"name": "পানি (৫০০ মিলি)", "category": "চা", "subcategory": "কফি ও ঠান্ডা", "price": 20.0, "unit": "বোতল", "image_key": "water"},

    # সিগারেট ও বিড়ি — একাধিক ক্যাটাগরি (Cigarette & Bidi Categories)
    {"name": "বেনসন এন্ড হেজেস", "category": "সিগারেট", "subcategory": "প্রিমিয়াম", "price": 18.0, "unit": "শলাকা", "image_key": "cig_benson"},
    {"name": "বেনসন (প্যাকেট)", "category": "সিগারেট", "subcategory": "প্রিমিয়াম", "price": 360.0, "unit": "প্যাকেট", "image_key": "cig_benson_pack"},
    {"name": "মার্লবোরো গোল্ড", "category": "সিগারেট", "subcategory": "প্রিমিয়াম", "price": 18.0, "unit": "শলাকা", "image_key": "cig_marlboro"},
    {"name": "গোল্ডলিফ", "category": "সিগারেট", "subcategory": "মিডিয়াম", "price": 13.0, "unit": "শলাকা", "image_key": "cig_goldleaf"},
    {"name": "গোল্ডলিফ (প্যাকেট)", "category": "সিগারেট", "subcategory": "মিডিয়াম", "price": 260.0, "unit": "প্যাকেট", "image_key": "cig_goldleaf_pack"},
    {"name": "জন প্লেয়ার", "category": "সিগারেট", "subcategory": "মিডিয়াম", "price": 12.0, "unit": "শলাকা", "image_key": "cig_johnplayer"},
    {"name": "নেভি", "category": "সিগারেট", "subcategory": "মিডিয়াম", "price": 10.0, "unit": "শলাকা", "image_key": "cig_navy"},
    {"name": "ডার্বি", "category": "সিগারেট", "subcategory": "বাজেট", "price": 7.0, "unit": "শলাকা", "image_key": "cig_derby"},
    {"name": "পাইলট", "category": "সিগারেট", "subcategory": "বাজেট", "price": 7.0, "unit": "শলাকা", "image_key": "cig_pilot"},
    {"name": "হলিউড", "category": "সিগারেট", "subcategory": "বাজেট", "price": 7.0, "unit": "শলাকা", "image_key": "cig_hollywood"},
    {"name": "রয়্যাল", "category": "সিগারেট", "subcategory": "বাজেট", "price": 6.0, "unit": "শলাকা", "image_key": "cig_royal"},
    {"name": "শেখ", "category": "সিগারেট", "subcategory": "বাজেট", "price": 6.0, "unit": "শলাকা", "image_key": "cig_sheikh"},
    {"name": "আকিজ বিড়ি (প্যাকেট)", "category": "সিগারেট", "subcategory": "বিড়ি", "price": 25.0, "unit": "প্যাকেট", "image_key": "bidi_akij"},
    {"name": "আকিজ বিড়ি (খুচরা)", "category": "সিগারেট", "subcategory": "বিড়ি", "price": 2.0, "unit": "শলাকা", "image_key": "bidi_akij"},
    {"name": "আবুল বিড়ি (প্যাকেট)", "category": "সিগারেট", "subcategory": "বিড়ি", "price": 20.0, "unit": "প্যাকেট", "image_key": "bidi_abul"},

    # পান ও সুপারি (Pan & Betel)
    {"name": "মিষ্টি পান", "category": "পান", "subcategory": "স্পেশাল পান", "price": 15.0, "unit": "খিলি", "image_key": "pan_sweet"},
    {"name": "জর্দা পান", "category": "পান", "subcategory": "জর্দা পান", "price": 15.0, "unit": "খিলি", "image_key": "pan_jorda"},
    {"name": "সাধারণ পান", "category": "পান", "subcategory": "সাদা পান", "price": 10.0, "unit": "খিলি", "image_key": "pan_plain"},
    {"name": "বাবা জর্দা পান", "category": "পান", "subcategory": "জর্দা পান", "price": 20.0, "unit": "খিলি", "image_key": "pan_baba"},

    # বিস্কুট — একাধিক ক্যাটাগরি (Biscuit Categories)
    {"name": "ওরিও ক্রিম", "category": "বিস্কুট", "subcategory": "ক্রিম বিস্কুট", "price": 20.0, "unit": "প্যাক", "image_key": "biscuit_oreo"},
    {"name": "লেক্সাস ক্রিম", "category": "বিস্কুট", "subcategory": "ক্রিম বিস্কুট", "price": 15.0, "unit": "প্যাক", "image_key": "biscuit_lexus"},
    {"name": "স্ট্রবেরি ক্রিম", "category": "বিস্কুট", "subcategory": "ক্রিম বিস্কুট", "price": 10.0, "unit": "প্যাক", "image_key": "biscuit_strawberry"},
    {"name": "চকলেট ক্রিম", "category": "বিস্কুট", "subcategory": "ক্রিম বিস্কুট", "price": 10.0, "unit": "প্যাক", "image_key": "biscuit_choc"},
    {"name": "প্রাণ টোস্ট", "category": "বিস্কুট", "subcategory": "টোস্ট ও নোনতা", "price": 15.0, "unit": "প্যাক", "image_key": "biscuit_toast"},
    {"name": "স্পেশাল টোস্ট (খুচরা)", "category": "বিস্কুট", "subcategory": "টোস্ট ও নোনতা", "price": 5.0, "unit": "পিস", "image_key": "biscuit_toast"},
    {"name": "পটেটো ক্র্যাকার্স", "category": "বিস্কুট", "subcategory": "টোস্ট ও নোনতা", "price": 15.0, "unit": "প্যাক", "image_key": "biscuit_crackers"},
    {"name": "নোনতা বিস্কুট", "category": "বিস্কুট", "subcategory": "টোস্ট ও নোনতা", "price": 10.0, "unit": "প্যাক", "image_key": "biscuit_salty"},
    {"name": "এনার্জি প্লাস", "category": "বিস্কুট", "subcategory": "মিষ্টি বিস্কুট", "price": 10.0, "unit": "প্যাক", "image_key": "biscuit_energy"},
    {"name": "মিল্ক বিস্কুট", "category": "বিস্কুট", "subcategory": "মিষ্টি বিস্কুট", "price": 10.0, "unit": "প্যাক", "image_key": "biscuit_milk"},
    {"name": "ডাইজেস্টিভ বিস্কুট", "category": "বিস্কুট", "subcategory": "মিষ্টি বিস্কুট", "price": 20.0, "unit": "প্যাক", "image_key": "biscuit_digestive"},
    {"name": "বাটার বিস্কুট", "category": "বিস্কুট", "subcategory": "ড্রাই কেক ও বাটার", "price": 15.0, "unit": "প্যাক", "image_key": "biscuit_butter"},
    {"name": "ড্রাই কেক", "category": "বিস্কুট", "subcategory": "ড্রাই কেক ও বাটার", "price": 15.0, "unit": "প্যাক", "image_key": "biscuit_cake"},

    # অন্যান্য নাস্তা (Snacks & Others)
    {"name": "বনরুটি", "category": "অন্যান্য", "subcategory": "নাস্তা", "price": 15.0, "unit": "পিস", "image_key": "snack_bun"},
    {"name": "ডিম কেক", "category": "অন্যান্য", "subcategory": "নাস্তা", "price": 20.0, "unit": "পিস", "image_key": "snack_egg_cake"},
    {"name": "চানাচুর", "category": "অন্যান্য", "subcategory": "নাস্তা", "price": 10.0, "unit": "প্যাক", "image_key": "snack_chanachur"},
    {"name": "চিপস", "category": "অন্যান্য", "subcategory": "নাস্তা", "price": 15.0, "unit": "প্যাক", "image_key": "snack_chips"},
    {"name": "লাইটার", "category": "অন্যান্য", "subcategory": "অন্যান্য", "price": 20.0, "unit": "পিস", "image_key": "other_lighter"},
    {"name": "দেশলাই", "category": "অন্যান্য", "subcategory": "অন্যান্য", "price": 5.0, "unit": "বক্স", "image_key": "other_match"},
]

IMAGE_KEY_BY_NAME: dict[str, str] = {
    str(item["name"]): str(item["image_key"]) for item in DEFAULT_PRODUCTS
}
