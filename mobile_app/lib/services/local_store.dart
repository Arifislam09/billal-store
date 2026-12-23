import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/store_models.dart';

/// Persistent local cache and full offline store using SharedPreferences.
class LocalStore {
  static const _kServerUrl = 'billal_server_url';
  static const _kOfflineMode = 'billal_offline_mode';
  static const _kToken = 'billal_auth_token';
  static const _kUser = 'billal_user_profile';
  static const _kProducts = 'billal_products_v1';
  static const _kCustomers = 'billal_customers_v1';
  static const _kLedger = 'billal_ledger_v1';
  static const _kNextId = 'billal_next_id';

  static const String defaultServerUrl = 'http://10.0.2.2:8000';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<String> getServerUrl() async {
    final p = await _prefs;
    return p.getString(_kServerUrl) ?? defaultServerUrl;
  }

  Future<void> setServerUrl(String url) async {
    final p = await _prefs;
    await p.setString(_kServerUrl, url.trim());
  }

  Future<bool> isOfflineMode() async {
    final p = await _prefs;
    return p.getBool(_kOfflineMode) ?? false;
  }

  Future<void> setOfflineMode(bool value) async {
    final p = await _prefs;
    await p.setBool(_kOfflineMode, value);
  }

  Future<String?> getToken() async {
    final p = await _prefs;
    return p.getString(_kToken);
  }

  Future<void> saveSession(String token, UserProfile user) async {
    final p = await _prefs;
    await p.setString(_kToken, token);
    await p.setString(_kUser, jsonEncode(user.toJson()));
  }

  Future<UserProfile?> getUser() async {
    final p = await _prefs;
    final raw = p.getString(_kUser);
    if (raw == null || raw.isEmpty) return null;
    return UserProfile.fromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
  }

  Future<void> clearSession() async {
    final p = await _prefs;
    await p.remove(_kToken);
    await p.remove(_kUser);
  }

  Future<int> nextId() async {
    final p = await _prefs;
    final next = (p.getInt(_kNextId) ?? 1000) + 1;
    await p.setInt(_kNextId, next);
    return next;
  }

  Future<List<Product>> getProducts() async {
    final p = await _prefs;
    final raw = p.getString(_kProducts);
    if (raw == null || raw.isEmpty) {
      final seeded = defaultSeedProducts();
      await saveProducts(seeded);
      return seeded;
    }
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => Product.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveProducts(List<Product> products) async {
    final p = await _prefs;
    await p.setString(
      _kProducts,
      jsonEncode(products.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<Customer>> getRawCustomers() async {
    final p = await _prefs;
    final raw = p.getString(_kCustomers);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => Customer.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveRawCustomers(List<Customer> customers) async {
    final p = await _prefs;
    await p.setString(
      _kCustomers,
      jsonEncode(customers.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<LedgerEntry>> getRawLedger() async {
    final p = await _prefs;
    final raw = p.getString(_kLedger);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List;
    return list
        .map((e) => LedgerEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> saveRawLedger(List<LedgerEntry> entries) async {
    final p = await _prefs;
    await p.setString(
      _kLedger,
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }

  static List<Product> defaultSeedProducts() {
    const items = <Map<String, dynamic>>[
      // চা ও পানীয়
      {'id': 1, 'name': 'লাল চা', 'category': 'চা', 'subcategory': 'গরম চা', 'price': 10.0, 'unit': 'কাপ'},
      {'id': 2, 'name': 'দুধ চা', 'category': 'চা', 'subcategory': 'গরম চা', 'price': 15.0, 'unit': 'কাপ'},
      {'id': 3, 'name': 'আদা চা', 'category': 'চা', 'subcategory': 'স্পেশাল চা', 'price': 12.0, 'unit': 'কাপ'},
      {'id': 4, 'name': 'লেবু চা', 'category': 'চা', 'subcategory': 'স্পেশাল চা', 'price': 12.0, 'unit': 'কাপ'},
      {'id': 5, 'name': 'মালাই চা', 'category': 'চা', 'subcategory': 'স্পেশাল চা', 'price': 25.0, 'unit': 'কাপ'},
      {'id': 6, 'name': 'কফি', 'category': 'চা', 'subcategory': 'কফি ও ঠান্ডা', 'price': 25.0, 'unit': 'কাপ'},
      {'id': 7, 'name': 'পানি (৫০০ মিলি)', 'category': 'চা', 'subcategory': 'কফি ও ঠান্ডা', 'price': 20.0, 'unit': 'বোতল'},

      // সিগারেট ও বিড়ি (অনেক ক্যাটাগরি)
      {'id': 8, 'name': 'বেনসন এন্ড হেজেস', 'category': 'সিগারেট', 'subcategory': 'প্রিমিয়াম', 'price': 18.0, 'unit': 'শলাকা'},
      {'id': 9, 'name': 'বেনসন (প্যাকেট)', 'category': 'সিগারেট', 'subcategory': 'প্রিমিয়াম', 'price': 360.0, 'unit': 'প্যাকেট'},
      {'id': 10, 'name': 'মার্লবোরো গোল্ড', 'category': 'সিগারেট', 'subcategory': 'প্রিমিয়াম', 'price': 18.0, 'unit': 'শলাকা'},
      {'id': 11, 'name': 'গোল্ডলিফ', 'category': 'সিগারেট', 'subcategory': 'মিডিয়াম', 'price': 13.0, 'unit': 'শলাকা'},
      {'id': 12, 'name': 'গোল্ডলিফ (প্যাকেট)', 'category': 'সিগারেট', 'subcategory': 'মিডিয়াম', 'price': 260.0, 'unit': 'প্যাকেট'},
      {'id': 13, 'name': 'জন প্লেয়ার', 'category': 'সিগারেট', 'subcategory': 'মিডিয়াম', 'price': 12.0, 'unit': 'শলাকা'},
      {'id': 14, 'name': 'নেভি', 'category': 'সিগারেট', 'subcategory': 'মিডিয়াম', 'price': 10.0, 'unit': 'শলাকা'},
      {'id': 15, 'name': 'ডার্বি', 'category': 'সিগারেট', 'subcategory': 'বাজেট', 'price': 7.0, 'unit': 'শলাকা'},
      {'id': 16, 'name': 'পাইলট', 'category': 'সিগারেট', 'subcategory': 'বাজেট', 'price': 7.0, 'unit': 'শলাকা'},
      {'id': 17, 'name': 'হলিউড', 'category': 'সিগারেট', 'subcategory': 'বাজেট', 'price': 7.0, 'unit': 'শলাকা'},
      {'id': 18, 'name': 'রয়্যাল', 'category': 'সিগারেট', 'subcategory': 'বাজেট', 'price': 6.0, 'unit': 'শলাকা'},
      {'id': 19, 'name': 'শেখ', 'category': 'সিগারেট', 'subcategory': 'বাজেট', 'price': 6.0, 'unit': 'শলাকা'},
      {'id': 20, 'name': 'আকিজ বিড়ি (প্যাকেট)', 'category': 'সিগারেট', 'subcategory': 'বিড়ি', 'price': 25.0, 'unit': 'প্যাকেট'},
      {'id': 21, 'name': 'আকিজ বিড়ি (খুচরা)', 'category': 'সিগারেট', 'subcategory': 'বিড়ি', 'price': 2.0, 'unit': 'শলাকা'},
      {'id': 22, 'name': 'আবুল বিড়ি (প্যাকেট)', 'category': 'সিগারেট', 'subcategory': 'বিড়ি', 'price': 20.0, 'unit': 'প্যাকেট'},

      // পান
      {'id': 23, 'name': 'মিষ্টি পান', 'category': 'পান', 'subcategory': 'স্পেশাল পান', 'price': 15.0, 'unit': 'খিলি'},
      {'id': 24, 'name': 'জর্দা পান', 'category': 'পান', 'subcategory': 'জর্দা পান', 'price': 15.0, 'unit': 'খিলি'},
      {'id': 25, 'name': 'সাধারণ পান', 'category': 'পান', 'subcategory': 'সাদা পান', 'price': 10.0, 'unit': 'খিলি'},
      {'id': 26, 'name': 'বাবা জর্দা পান', 'category': 'পান', 'subcategory': 'জর্দা পান', 'price': 20.0, 'unit': 'খিলি'},

      // বিস্কুট (অনেক ক্যাটাগরি)
      {'id': 27, 'name': 'ওরিও ক্রিম', 'category': 'বিস্কুট', 'subcategory': 'ক্রিম বিস্কুট', 'price': 20.0, 'unit': 'প্যাক'},
      {'id': 28, 'name': 'লেক্সাস ক্রিম', 'category': 'বিস্কুট', 'subcategory': 'ক্রিম বিস্কুট', 'price': 15.0, 'unit': 'প্যাক'},
      {'id': 29, 'name': 'স্ট্রবেরি ক্রিম', 'category': 'বিস্কুট', 'subcategory': 'ক্রিম বিস্কুট', 'price': 10.0, 'unit': 'প্যাক'},
      {'id': 30, 'name': 'চকলেট ক্রিম', 'category': 'বিস্কুট', 'subcategory': 'ক্রিম বিস্কুট', 'price': 10.0, 'unit': 'প্যাক'},
      {'id': 31, 'name': 'প্রাণ টোস্ট', 'category': 'বিস্কুট', 'subcategory': 'টোস্ট ও নোনতা', 'price': 15.0, 'unit': 'প্যাক'},
      {'id': 32, 'name': 'স্পেশাল টোস্ট (খুচরা)', 'category': 'বিস্কুট', 'subcategory': 'টোস্ট ও নোনতা', 'price': 5.0, 'unit': 'পিস'},
      {'id': 33, 'name': 'পটেটো ক্র্যাকার্স', 'category': 'বিস্কুট', 'subcategory': 'টোস্ট ও নোনতা', 'price': 15.0, 'unit': 'প্যাক'},
      {'id': 34, 'name': 'নোনতা বিস্কুট', 'category': 'বিস্কুট', 'subcategory': 'টোস্ট ও নোনতা', 'price': 10.0, 'unit': 'প্যাক'},
      {'id': 35, 'name': 'এনার্জি প্লাস', 'category': 'বিস্কুট', 'subcategory': 'মিষ্টি বিস্কুট', 'price': 10.0, 'unit': 'প্যাক'},
      {'id': 36, 'name': 'মিল্ক বিস্কুট', 'category': 'বিস্কুট', 'subcategory': 'মিষ্টি বিস্কুট', 'price': 10.0, 'unit': 'প্যাক'},
      {'id': 37, 'name': 'ডাইজেস্টিভ বিস্কুট', 'category': 'বিস্কুট', 'subcategory': 'মিষ্টি বিস্কুট', 'price': 20.0, 'unit': 'প্যাক'},
      {'id': 38, 'name': 'বাটার বিস্কুট', 'category': 'বিস্কুট', 'subcategory': 'ড্রাই কেক ও বাটার', 'price': 15.0, 'unit': 'প্যাক'},
      {'id': 39, 'name': 'ড্রাই কেক', 'category': 'বিস্কুট', 'subcategory': 'ড্রাই কেক ও বাটার', 'price': 15.0, 'unit': 'প্যাক'},

      // অন্যান্য নাস্তা
      {'id': 40, 'name': 'বনরুটি', 'category': 'অন্যান্য', 'subcategory': 'নাস্তা', 'price': 15.0, 'unit': 'পিস'},
      {'id': 41, 'name': 'ডিম কেক', 'category': 'অন্যান্য', 'subcategory': 'নাস্তা', 'price': 20.0, 'unit': 'পিস'},
      {'id': 42, 'name': 'চানাচুর', 'category': 'অন্যান্য', 'subcategory': 'নাস্তা', 'price': 10.0, 'unit': 'প্যাক'},
      {'id': 43, 'name': 'চিপস', 'category': 'অন্যান্য', 'subcategory': 'নাস্তা', 'price': 15.0, 'unit': 'প্যাক'},
      {'id': 44, 'name': 'লাইটার', 'category': 'অন্যান্য', 'subcategory': 'অন্যান্য', 'price': 20.0, 'unit': 'পিস'},
      {'id': 45, 'name': 'দেশলাই', 'category': 'অন্যান্য', 'subcategory': 'অন্যান্য', 'price': 5.0, 'unit': 'বক্স'},
    ];
    return items.map((e) => Product.fromJson(e)).toList();
  }
}
