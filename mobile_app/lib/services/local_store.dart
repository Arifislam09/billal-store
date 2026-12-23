import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/store_models.dart';

/// Persistent local cache and full offline store using SharedPreferences.
class LocalStore {
  static const _kServerUrl = 'billal_server_url';
  static const _kOfflineMode = 'billal_offline_mode';
  static const _kToken = 'billal_auth_token';
  static const _kRole = 'billal_auth_role';
  static const _kOwnerPin = 'billal_offline_owner_pin';
  static const _kUser = 'billal_user_profile';
  static const _kPortalCustomer = 'billal_portal_customer';
  static const _kProducts = 'billal_products_v1';
  static const _kCustomers = 'billal_customers_v1';
  static const _kLedger = 'billal_ledger_v1';
  static const _kNextId = 'billal_next_id';
  static const _kThemeId = 'billal_theme_id';

  static const String defaultServerUrl = 'http://10.0.2.2:8000';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<String> getThemeId() async {
    final p = await _prefs;
    return p.getString(_kThemeId) ?? 'royal';
  }

  Future<void> setThemeId(String id) async {
    final p = await _prefs;
    await p.setString(_kThemeId, id);
  }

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

  Future<String> getRole() async {
    final p = await _prefs;
    return p.getString(_kRole) ?? 'owner';
  }

  Future<String?> getOfflineOwnerPin() async {
    final p = await _prefs;
    return p.getString(_kOwnerPin);
  }

  Future<void> setOfflineOwnerPin(String pin) async {
    final p = await _prefs;
    await p.setString(_kOwnerPin, pin);
  }

  Future<void> saveSession(
    String token,
    UserProfile user, {
    String role = 'owner',
  }) async {
    final p = await _prefs;
    await p.setString(_kToken, token);
    await p.setString(_kRole, role);
    await p.setString(_kUser, jsonEncode(user.toJson()));
  }

  Future<void> saveCustomerSession(String token, Customer customer) async {
    final p = await _prefs;
    await p.setString(_kToken, token);
    await p.setString(_kRole, 'customer');
    await p.setString(_kPortalCustomer, jsonEncode(customer.toJson()));
  }

  Future<Customer?> getPortalCustomer() async {
    final p = await _prefs;
    final raw = p.getString(_kPortalCustomer);
    if (raw == null || raw.isEmpty) return null;
    return Customer.fromJson(
      Map<String, dynamic>.from(jsonDecode(raw) as Map),
    );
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
    await p.remove(_kRole);
    await p.remove(_kUser);
    await p.remove(_kPortalCustomer);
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
      {'id': 1, 'name': 'লাল চা', 'category': 'চা', 'subcategory': 'গরম চা', 'price': 10.0, 'unit': 'কাপ', 'image_key': 'tea_red'},
      {'id': 2, 'name': 'দুধ চা', 'category': 'চা', 'subcategory': 'গরম চা', 'price': 15.0, 'unit': 'কাপ', 'image_key': 'tea_milk'},
      {'id': 3, 'name': 'আদা চা', 'category': 'চা', 'subcategory': 'স্পেশাল চা', 'price': 12.0, 'unit': 'কাপ', 'image_key': 'tea_ginger'},
      {'id': 4, 'name': 'লেবু চা', 'category': 'চা', 'subcategory': 'স্পেশাল চা', 'price': 12.0, 'unit': 'কাপ', 'image_key': 'tea_lemon'},
      {'id': 5, 'name': 'মালাই চা', 'category': 'চা', 'subcategory': 'স্পেশাল চা', 'price': 25.0, 'unit': 'কাপ', 'image_key': 'tea_malai'},
      {'id': 6, 'name': 'কফি', 'category': 'চা', 'subcategory': 'কফি ও ঠান্ডা', 'price': 25.0, 'unit': 'কাপ', 'image_key': 'coffee'},
      {'id': 7, 'name': 'পানি (৫০০ মিলি)', 'category': 'চা', 'subcategory': 'কফি ও ঠান্ডা', 'price': 20.0, 'unit': 'বোতল', 'image_key': 'water'},

      // সিগারেট ও বিড়ি (অনেক ক্যাটাগরি)
      {'id': 8, 'name': 'বেনসন এন্ড হেজেস', 'category': 'সিগারেট', 'subcategory': 'প্রিমিয়াম', 'price': 18.0, 'unit': 'শলাকা', 'image_key': 'cig_benson'},
      {'id': 9, 'name': 'বেনসন (প্যাকেট)', 'category': 'সিগারেট', 'subcategory': 'প্রিমিয়াম', 'price': 360.0, 'unit': 'প্যাকেট', 'image_key': 'cig_benson_pack'},
      {'id': 10, 'name': 'মার্লবোরো গোল্ড', 'category': 'সিগারেট', 'subcategory': 'প্রিমিয়াম', 'price': 18.0, 'unit': 'শলাকা', 'image_key': 'cig_marlboro'},
      {'id': 11, 'name': 'গোল্ডলিফ', 'category': 'সিগারেট', 'subcategory': 'মিডিয়াম', 'price': 13.0, 'unit': 'শলাকা', 'image_key': 'cig_goldleaf'},
      {'id': 12, 'name': 'গোল্ডলিফ (প্যাকেট)', 'category': 'সিগারেট', 'subcategory': 'মিডিয়াম', 'price': 260.0, 'unit': 'প্যাকেট', 'image_key': 'cig_goldleaf_pack'},
      {'id': 13, 'name': 'জন প্লেয়ার', 'category': 'সিগারেট', 'subcategory': 'মিডিয়াম', 'price': 12.0, 'unit': 'শলাকা', 'image_key': 'cig_johnplayer'},
      {'id': 14, 'name': 'নেভি', 'category': 'সিগারেট', 'subcategory': 'মিডিয়াম', 'price': 10.0, 'unit': 'শলাকা', 'image_key': 'cig_navy'},
      {'id': 15, 'name': 'ডার্বি', 'category': 'সিগারেট', 'subcategory': 'বাজেট', 'price': 7.0, 'unit': 'শলাকা', 'image_key': 'cig_derby'},
      {'id': 16, 'name': 'পাইলট', 'category': 'সিগারেট', 'subcategory': 'বাজেট', 'price': 7.0, 'unit': 'শলাকা', 'image_key': 'cig_pilot'},
      {'id': 17, 'name': 'হলিউড', 'category': 'সিগারেট', 'subcategory': 'বাজেট', 'price': 7.0, 'unit': 'শলাকা', 'image_key': 'cig_hollywood'},
      {'id': 18, 'name': 'রয়্যাল', 'category': 'সিগারেট', 'subcategory': 'বাজেট', 'price': 6.0, 'unit': 'শলাকা', 'image_key': 'cig_royal'},
      {'id': 19, 'name': 'শেখ', 'category': 'সিগারেট', 'subcategory': 'বাজেট', 'price': 6.0, 'unit': 'শলাকা', 'image_key': 'cig_sheikh'},
      {'id': 20, 'name': 'আকিজ বিড়ি (প্যাকেট)', 'category': 'সিগারেট', 'subcategory': 'বিড়ি', 'price': 25.0, 'unit': 'প্যাকেট', 'image_key': 'bidi_akij'},
      {'id': 21, 'name': 'আকিজ বিড়ি (খুচরা)', 'category': 'সিগারেট', 'subcategory': 'বিড়ি', 'price': 2.0, 'unit': 'শলাকা', 'image_key': 'bidi_akij'},
      {'id': 22, 'name': 'আবুল বিড়ি (প্যাকেট)', 'category': 'সিগারেট', 'subcategory': 'বিড়ি', 'price': 20.0, 'unit': 'প্যাকেট', 'image_key': 'bidi_abul'},

      // পান
      {'id': 23, 'name': 'মিষ্টি পান', 'category': 'পান', 'subcategory': 'স্পেশাল পান', 'price': 15.0, 'unit': 'খিলি', 'image_key': 'pan_sweet'},
      {'id': 24, 'name': 'জর্দা পান', 'category': 'পান', 'subcategory': 'জর্দা পান', 'price': 15.0, 'unit': 'খিলি', 'image_key': 'pan_jorda'},
      {'id': 25, 'name': 'সাধারণ পান', 'category': 'পান', 'subcategory': 'সাদা পান', 'price': 10.0, 'unit': 'খিলি', 'image_key': 'pan_plain'},
      {'id': 26, 'name': 'বাবা জর্দা পান', 'category': 'পান', 'subcategory': 'জর্দা পান', 'price': 20.0, 'unit': 'খিলি', 'image_key': 'pan_baba'},

      // বিস্কুট (অনেক ক্যাটাগরি)
      {'id': 27, 'name': 'ওরিও ক্রিম', 'category': 'বিস্কুট', 'subcategory': 'ক্রিম বিস্কুট', 'price': 20.0, 'unit': 'প্যাক', 'image_key': 'biscuit_oreo'},
      {'id': 28, 'name': 'লেক্সাস ক্রিম', 'category': 'বিস্কুট', 'subcategory': 'ক্রিম বিস্কুট', 'price': 15.0, 'unit': 'প্যাক', 'image_key': 'biscuit_lexus'},
      {'id': 29, 'name': 'স্ট্রবেরি ক্রিম', 'category': 'বিস্কুট', 'subcategory': 'ক্রিম বিস্কুট', 'price': 10.0, 'unit': 'প্যাক', 'image_key': 'biscuit_strawberry'},
      {'id': 30, 'name': 'চকলেট ক্রিম', 'category': 'বিস্কুট', 'subcategory': 'ক্রিম বিস্কুট', 'price': 10.0, 'unit': 'প্যাক', 'image_key': 'biscuit_choc'},
      {'id': 31, 'name': 'প্রাণ টোস্ট', 'category': 'বিস্কুট', 'subcategory': 'টোস্ট ও নোনতা', 'price': 15.0, 'unit': 'প্যাক', 'image_key': 'biscuit_toast'},
      {'id': 32, 'name': 'স্পেশাল টোস্ট (খুচরা)', 'category': 'বিস্কুট', 'subcategory': 'টোস্ট ও নোনতা', 'price': 5.0, 'unit': 'পিস', 'image_key': 'biscuit_toast'},
      {'id': 33, 'name': 'পটেটো ক্র্যাকার্স', 'category': 'বিস্কুট', 'subcategory': 'টোস্ট ও নোনতা', 'price': 15.0, 'unit': 'প্যাক', 'image_key': 'biscuit_crackers'},
      {'id': 34, 'name': 'নোনতা বিস্কুট', 'category': 'বিস্কুট', 'subcategory': 'টোস্ট ও নোনতা', 'price': 10.0, 'unit': 'প্যাক', 'image_key': 'biscuit_salty'},
      {'id': 35, 'name': 'এনার্জি প্লাস', 'category': 'বিস্কুট', 'subcategory': 'মিষ্টি বিস্কুট', 'price': 10.0, 'unit': 'প্যাক', 'image_key': 'biscuit_energy'},
      {'id': 36, 'name': 'মিল্ক বিস্কুট', 'category': 'বিস্কুট', 'subcategory': 'মিষ্টি বিস্কুট', 'price': 10.0, 'unit': 'প্যাক', 'image_key': 'biscuit_milk'},
      {'id': 37, 'name': 'ডাইজেস্টিভ বিস্কুট', 'category': 'বিস্কুট', 'subcategory': 'মিষ্টি বিস্কুট', 'price': 20.0, 'unit': 'প্যাক', 'image_key': 'biscuit_digestive'},
      {'id': 38, 'name': 'বাটার বিস্কুট', 'category': 'বিস্কুট', 'subcategory': 'ড্রাই কেক ও বাটার', 'price': 15.0, 'unit': 'প্যাক', 'image_key': 'biscuit_butter'},
      {'id': 39, 'name': 'ড্রাই কেক', 'category': 'বিস্কুট', 'subcategory': 'ড্রাই কেক ও বাটার', 'price': 15.0, 'unit': 'প্যাক', 'image_key': 'biscuit_cake'},

      // অন্যান্য নাস্তা
      {'id': 40, 'name': 'বনরুটি', 'category': 'অন্যান্য', 'subcategory': 'নাস্তা', 'price': 15.0, 'unit': 'পিস', 'image_key': 'snack_bun'},
      {'id': 41, 'name': 'ডিম কেক', 'category': 'অন্যান্য', 'subcategory': 'নাস্তা', 'price': 20.0, 'unit': 'পিস', 'image_key': 'snack_egg_cake'},
      {'id': 42, 'name': 'চানাচুর', 'category': 'অন্যান্য', 'subcategory': 'নাস্তা', 'price': 10.0, 'unit': 'প্যাক', 'image_key': 'snack_chanachur'},
      {'id': 43, 'name': 'চিপস', 'category': 'অন্যান্য', 'subcategory': 'নাস্তা', 'price': 15.0, 'unit': 'প্যাক', 'image_key': 'snack_chips'},
      {'id': 44, 'name': 'লাইটার', 'category': 'অন্যান্য', 'subcategory': 'অন্যান্য', 'price': 20.0, 'unit': 'পিস', 'image_key': 'other_lighter'},
      {'id': 45, 'name': 'দেশলাই', 'category': 'অন্যান্য', 'subcategory': 'অন্যান্য', 'price': 5.0, 'unit': 'বক্স', 'image_key': 'other_match'},
    ];
    return items.map((e) => Product.fromJson(e)).toList();
  }
}
