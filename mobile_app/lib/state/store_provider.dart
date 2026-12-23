import 'package:flutter/material.dart';

import '../models/store_models.dart';
import '../services/api_client.dart';
import '../services/local_store.dart';

class AppThemeChoice {
  final String id;
  final String name;
  final Color primary;
  final Color dark;
  final Color soft;

  const AppThemeChoice({
    required this.id,
    required this.name,
    required this.primary,
    required this.dark,
    required this.soft,
  });
}

const List<AppThemeChoice> appThemeChoices = [
  AppThemeChoice(
    id: 'royal',
    name: 'রয়্যাল নীল',
    primary: Color(0xFF1D4ED8),
    dark: Color(0xFF1E3A8A),
    soft: Color(0xFFDBEAFE),
  ),
  AppThemeChoice(
    id: 'amber',
    name: 'চা ও গোল্ড',
    primary: Color(0xFFB45309),
    dark: Color(0xFF78350F),
    soft: Color(0xFFFEF3C7),
  ),
  AppThemeChoice(
    id: 'purple',
    name: 'মডার্ন বেগুনি',
    primary: Color(0xFF6D28D9),
    dark: Color(0xFF4C1D95),
    soft: Color(0xFFEDE9FE),
  ),
  AppThemeChoice(
    id: 'rose',
    name: 'ক্রিমসন লাল',
    primary: Color(0xFFBE123C),
    dark: Color(0xFF881337),
    soft: Color(0xFFFFE4E6),
  ),
  AppThemeChoice(
    id: 'teal',
    name: 'সবুজ টিল',
    primary: Color(0xFF0F766E),
    dark: Color(0xFF115E59),
    soft: Color(0xFFCCFBF1),
  ),
];

class StoreProvider extends ChangeNotifier {
  final LocalStore _local = LocalStore();
  late final BillalApiClient _api;

  bool initialized = false;
  bool loading = false;
  bool offlineMode = false;
  String serverUrl = LocalStore.defaultServerUrl;
  String themeId = 'royal';

  AppThemeChoice get themeChoice => appThemeChoices.firstWhere(
        (t) => t.id == themeId,
        orElse: () => appThemeChoices.first,
      );

  UserProfile? user;
  List<Product> products = [];
  List<Customer> customers = [];
  Customer? selectedCustomer;
  DashboardSummary? summary;

  StoreProvider() {
    _api = BillalApiClient(baseUrl: serverUrl);
  }

  bool get isLoggedIn => user != null;

  List<String> get categories {
    const preferredOrder = ['চা', 'সিগারেট', 'পান', 'বিস্কুট', 'অন্যান্য'];
    final set = products.where((p) => p.isActive).map((p) => p.category).toSet();
    final ordered = <String>[];
    for (final cat in preferredOrder) {
      if (set.remove(cat)) ordered.add(cat);
    }
    ordered.addAll(set.toList()..sort());
    return ['সব', ...ordered];
  }

  List<String> subcategoriesFor(String category) {
    if (category == 'সব') return const [];
    final subs = products
        .where((p) => p.isActive && p.category == category)
        .map((p) => p.subcategory)
        .toSet()
        .toList();
    if (subs.length <= 1) return const [];
    return ['সব', ...subs];
  }

  Future<void> initialize() async {
    serverUrl = await _local.getServerUrl();
    offlineMode = await _local.isOfflineMode();
    themeId = await _local.getThemeId();
    _api.baseUrl = serverUrl;
    _api.accessToken = await _local.getToken();
    user = await _local.getUser();

    if (user != null) {
      await refreshAll();
    }
    initialized = true;
    notifyListeners();
  }

  Future<void> setThemeId(String id) async {
    themeId = id;
    await _local.setThemeId(id);
    notifyListeners();
  }

  Future<void> updateServerSettings({
    required String url,
    required bool offline,
  }) async {
    serverUrl = url.trim();
    offlineMode = offline;
    _api.baseUrl = serverUrl;
    await _local.setServerUrl(serverUrl);
    await _local.setOfflineMode(offlineMode);
    notifyListeners();
  }

  Future<String?> requestOtp(String rawPhone) async {
    final phone = normalizeBdPhone(rawPhone);
    if (!RegExp(r'^01[3-9]\d{8}$').hasMatch(phone)) {
      throw ApiException('সঠিক মোবাইল নম্বর দিন (যেমন: 017XXXXXXXX)');
    }
    if (offlineMode) {
      return '1234';
    }
    final res = await _api.requestOtp(phone);
    return res['debug_otp']?.toString();
  }

  Future<void> verifyOtp({
    required String rawPhone,
    required String otp,
    String? name,
    String? storeName,
  }) async {
    final phone = normalizeBdPhone(rawPhone);
    if (offlineMode) {
      if (otp.trim() != '1234') {
        throw ApiException('ভুল OTP কোড (অফলাইন/ডেমো কোড: 1234)');
      }
      final profile = UserProfile(
        id: 1,
        phone: phone,
        name: (name?.trim().isNotEmpty ?? false) ? name!.trim() : 'বিল্লাল',
        storeName: (storeName?.trim().isNotEmpty ?? false)
            ? storeName!.trim()
            : 'বিল্লাল স্টোর',
      );
      await _local.saveSession('offline-token', profile);
      _api.accessToken = 'offline-token';
      user = profile;
      await refreshAll();
      notifyListeners();
      return;
    }

    final data = await _api.verifyOtp(
      phone: phone,
      otp: otp.trim(),
      name: name,
      storeName: storeName,
    );
    final token = data['access_token'].toString();
    final profile = UserProfile.fromJson(
      Map<String, dynamic>.from(data['user'] as Map),
    );
    _api.accessToken = token;
    await _local.saveSession(token, profile);
    user = profile;
    await refreshAll();
    notifyListeners();
  }

  Future<void> logout() async {
    await _local.clearSession();
    _api.accessToken = null;
    user = null;
    selectedCustomer = null;
    notifyListeners();
  }

  Future<void> refreshAll() async {
    loading = true;
    notifyListeners();
    try {
      if (offlineMode) {
        await _loadOfflineState();
      } else {
        final fetchedProducts = await _api.getProducts();
        final fetchedCustomers = await _api.getCustomers();
        final fetchedSummary = await _api.getSummary();
        products = fetchedProducts;
        customers = fetchedCustomers;
        summary = fetchedSummary;
        await _local.saveProducts(products);
        await _local.saveRawCustomers(customers);
      }
      _syncSelectedCustomer();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _loadOfflineState() async {
    products = await _local.getProducts();
    final rawCustomers = await _local.getRawCustomers();
    final ledger = await _local.getRawLedger();

    customers = rawCustomers.map((c) {
      final entries = ledger.where((e) => e.customerId == c.id).toList();
      final totalBaki = entries
          .where((e) => !e.isPayment)
          .fold<double>(0, (s, e) => s + e.totalAmount);
      final totalPaid = entries
          .where((e) => e.isPayment)
          .fold<double>(0, (s, e) => s + e.totalAmount);
      final lastActivity = entries.isNotEmpty ? entries.first.createdAt : null;
      return Customer(
        id: c.id,
        name: c.name,
        phone: c.phone,
        whatsappPhone: normalizeWhatsappPhone(c.phone),
        address: c.address,
        note: c.note,
        totalBaki: totalBaki,
        totalPaid: totalPaid,
        dueAmount: (totalBaki - totalPaid).clamp(0, double.infinity),
        lastActivity: lastActivity,
      );
    }).toList()
      ..sort((a, b) => b.dueAmount.compareTo(a.dueAmount));

    final todayPrefix = DateTime.now().toIso8601String().substring(0, 10);
    final todayBaki = ledger
        .where((e) => !e.isPayment && e.createdAt.startsWith(todayPrefix))
        .fold<double>(0, (s, e) => s + e.totalAmount);
    final todayPaid = ledger
        .where((e) => e.isPayment && e.createdAt.startsWith(todayPrefix))
        .fold<double>(0, (s, e) => s + e.totalAmount);
    final totalDue = customers.fold<double>(0, (s, c) => s + c.dueAmount);

    summary = DashboardSummary(
      storeName: user?.storeName ?? 'বিল্লাল স্টোর',
      totalDue: totalDue,
      todayBaki: todayBaki,
      todayPaid: todayPaid,
      customersWithDue: customers.where((c) => c.dueAmount > 0).length,
      totalCustomers: customers.length,
      totalProducts: products.where((p) => p.isActive).length,
    );
  }

  void _syncSelectedCustomer() {
    if (selectedCustomer == null) return;
    final match = customers.where((c) => c.id == selectedCustomer!.id);
    selectedCustomer = match.isNotEmpty ? match.first : null;
  }

  void selectCustomer(Customer? customer) {
    selectedCustomer = customer;
    notifyListeners();
  }

  Future<Customer> createCustomer({
    required String name,
    required String rawPhone,
    String address = '',
    String note = '',
  }) async {
    final phone = normalizeBdPhone(rawPhone);
    if (!RegExp(r'^01[3-9]\d{8}$').hasMatch(phone)) {
      throw ApiException('সঠিক মোবাইল নম্বর দিন (যেমন: 017XXXXXXXX)');
    }
    if (offlineMode) {
      final list = await _local.getRawCustomers();
      if (list.any((c) => c.phone == phone)) {
        throw ApiException('এই মোবাইল নম্বরের কাস্টমার আগে থেকেই আছে');
      }
      final newCustomer = Customer(
        id: await _local.nextId(),
        name: name.trim(),
        phone: phone,
        whatsappPhone: normalizeWhatsappPhone(phone),
        address: address.trim(),
        note: note.trim(),
      );
      list.add(newCustomer);
      await _local.saveRawCustomers(list);
      await refreshAll();
      final created = customers.firstWhere((c) => c.id == newCustomer.id);
      selectedCustomer = created;
      notifyListeners();
      return created;
    }

    final created = await _api.createCustomer(
      name: name.trim(),
      phone: phone,
      address: address.trim(),
      note: note.trim(),
    );
    await refreshAll();
    selectedCustomer =
        customers.firstWhere((c) => c.id == created.id, orElse: () => created);
    notifyListeners();
    return selectedCustomer!;
  }

  Future<void> deleteCustomer(int customerId) async {
    if (offlineMode) {
      final list = await _local.getRawCustomers();
      list.removeWhere((c) => c.id == customerId);
      await _local.saveRawCustomers(list);
      final ledger = await _local.getRawLedger();
      ledger.removeWhere((e) => e.customerId == customerId);
      await _local.saveRawLedger(ledger);
    } else {
      await _api.deleteCustomer(customerId);
    }
    if (selectedCustomer?.id == customerId) {
      selectedCustomer = null;
    }
    await refreshAll();
  }

  /// Immediately records a product into the selected customer's Baki Khata.
  Future<LedgerEntry> addProductBaki({
    required Customer customer,
    required Product product,
    double quantity = 1,
    String note = '',
  }) async {
    if (offlineMode) {
      final ledger = await _local.getRawLedger();
      final entry = LedgerEntry(
        id: await _local.nextId(),
        customerId: customer.id,
        entryType: 'baki',
        productId: product.id,
        productName: product.name,
        category: product.category,
        subcategory: product.subcategory,
        quantity: quantity,
        unitPrice: product.price,
        totalAmount: product.price * quantity,
        note: note.trim(),
        createdAt: DateTime.now().toIso8601String(),
      );
      ledger.insert(0, entry);
      await _local.saveRawLedger(ledger);
      await refreshAll();
      return entry;
    }

    final res = await _api.addBaki(
      customerId: customer.id,
      productId: product.id,
      quantity: quantity,
      note: note,
    );
    final entry = LedgerEntry.fromJson(
      Map<String, dynamic>.from(res['entry'] as Map),
    );
    await refreshAll();
    return entry;
  }

  Future<LedgerEntry> addCustomBaki({
    required Customer customer,
    required String productName,
    required double amount,
    String note = '',
  }) async {
    if (offlineMode) {
      final ledger = await _local.getRawLedger();
      final entry = LedgerEntry(
        id: await _local.nextId(),
        customerId: customer.id,
        entryType: 'baki',
        productId: null,
        productName: productName.trim(),
        category: 'অন্যান্য',
        subcategory: 'কাস্টম',
        quantity: 1,
        unitPrice: amount,
        totalAmount: amount,
        note: note.trim(),
        createdAt: DateTime.now().toIso8601String(),
      );
      ledger.insert(0, entry);
      await _local.saveRawLedger(ledger);
      await refreshAll();
      return entry;
    }

    final res = await _api.addBaki(
      customerId: customer.id,
      productName: productName.trim(),
      unitPrice: amount,
      quantity: 1,
      note: note,
    );
    final entry = LedgerEntry.fromJson(
      Map<String, dynamic>.from(res['entry'] as Map),
    );
    await refreshAll();
    return entry;
  }

  Future<void> recordPayment({
    required int customerId,
    required double amount,
    String note = '',
  }) async {
    if (offlineMode) {
      final ledger = await _local.getRawLedger();
      ledger.insert(
        0,
        LedgerEntry(
          id: await _local.nextId(),
          customerId: customerId,
          entryType: 'payment',
          productId: null,
          productName: 'টাকা জমা',
          category: 'জমা',
          subcategory: 'নগদ',
          quantity: 1,
          unitPrice: amount,
          totalAmount: amount,
          note: note.trim(),
          createdAt: DateTime.now().toIso8601String(),
        ),
      );
      await _local.saveRawLedger(ledger);
      await refreshAll();
      return;
    }

    await _api.addPayment(customerId: customerId, amount: amount, note: note);
    await refreshAll();
  }

  Future<void> deleteLedgerEntry(int entryId) async {
    if (offlineMode) {
      final ledger = await _local.getRawLedger();
      ledger.removeWhere((e) => e.id == entryId);
      await _local.saveRawLedger(ledger);
      await refreshAll();
      return;
    }
    await _api.deleteLedgerEntry(entryId);
    await refreshAll();
  }

  Future<List<LedgerEntry>> fetchCustomerLedger(int customerId) async {
    if (offlineMode) {
      final ledger = await _local.getRawLedger();
      return ledger.where((e) => e.customerId == customerId).toList();
    }
    final data = await _api.getCustomerLedger(customerId);
    final list = data['entries'] as List;
    return list
        .map((e) => LedgerEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> addProduct({
    required String name,
    required String category,
    required String subcategory,
    required double price,
    required String unit,
  }) async {
    if (offlineMode) {
      final list = await _local.getProducts();
      list.add(
        Product(
          id: await _local.nextId(),
          name: name.trim(),
          category: category.trim(),
          subcategory: subcategory.trim(),
          price: price,
          unit: unit.trim(),
        ),
      );
      await _local.saveProducts(list);
      await refreshAll();
      return;
    }
    await _api.createProduct(
      name: name.trim(),
      category: category.trim(),
      subcategory: subcategory.trim(),
      price: price,
      unit: unit.trim(),
    );
    await refreshAll();
  }

  Future<void> updateProduct(
    int id, {
    String? name,
    String? category,
    String? subcategory,
    double? price,
    String? unit,
  }) async {
    if (offlineMode) {
      final list = await _local.getProducts();
      final idx = list.indexWhere((p) => p.id == id);
      if (idx != -1) {
        list[idx] = list[idx].copyWith(
          name: name?.trim(),
          category: category?.trim(),
          subcategory: subcategory?.trim(),
          price: price,
          unit: unit?.trim(),
        );
        await _local.saveProducts(list);
        await refreshAll();
      }
      return;
    }
    await _api.updateProduct(
      id,
      name: name,
      category: category,
      subcategory: subcategory,
      price: price,
      unit: unit,
    );
    await refreshAll();
  }

  Future<void> deleteProduct(int id) async {
    if (offlineMode) {
      final list = await _local.getProducts();
      list.removeWhere((p) => p.id == id);
      await _local.saveProducts(list);
      await refreshAll();
      return;
    }
    await _api.deleteProduct(id);
    await refreshAll();
  }

  Future<void> updateStoreProfile({
    required String name,
    required String storeName,
  }) async {
    if (offlineMode) {
      if (user == null) return;
      final updated = UserProfile(
        id: user!.id,
        phone: user!.phone,
        name: name.trim(),
        storeName: storeName.trim(),
      );
      await _local.saveSession('offline-token', updated);
      user = updated;
      await refreshAll();
      return;
    }
    final updated = await _api.updateProfile(
      name: name.trim(),
      storeName: storeName.trim(),
    );
    final token = _api.accessToken ?? '';
    await _local.saveSession(token, updated);
    user = updated;
    await refreshAll();
  }
}
