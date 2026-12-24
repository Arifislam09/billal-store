import 'dart:math';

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
  String role = 'owner'; // 'owner' or 'customer'

  UserProfile? user;
  List<Product> products = [];
  List<Customer> customers = [];
  List<LedgerEntry> pendingApprovals = [];
  Customer? selectedCustomer;
  DashboardSummary? summary;

  // Customer portal state
  Customer? portalCustomer;
  String portalStoreName = 'বিল্লাল স্টোর';
  String portalStorePhone = '';
  List<LedgerEntry> portalEntries = [];

  // Shared multi-item cart
  final List<CartItem> cart = [];

  StoreProvider() {
    _api = BillalApiClient(baseUrl: serverUrl);
  }

  AppThemeChoice get themeChoice => appThemeChoices.firstWhere(
        (t) => t.id == themeId,
        orElse: () => appThemeChoices.first,
      );

  bool get isLoggedIn =>
      role == 'customer' ? portalCustomer != null : user != null;

  double get cartTotal =>
      cart.fold<double>(0, (sum, item) => sum + item.totalAmount);

  double get cartItemCount =>
      cart.fold<double>(0, (sum, item) => sum + item.quantity);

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
    role = await _local.getRole();
    _api.baseUrl = serverUrl;
    _api.accessToken = await _local.getToken();

    if (role == 'customer') {
      portalCustomer = await _local.getPortalCustomer();
      if (portalCustomer != null) {
        try {
          await refreshCustomerPortal();
        } catch (_) {}
      }
    } else {
      user = await _local.getUser();
      if (user != null) {
        try {
          await refreshAll();
        } catch (_) {}
      }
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
    if (offlineMode) return '1234';
    final res = await _api.requestOtp(phone);
    return res['debug_otp']?.toString();
  }

  Future<void> verifyOtp({
    required String rawPhone,
    required String otp,
    required String pin,
    String? name,
    String? storeName,
  }) async {
    final phone = normalizeBdPhone(rawPhone);
    if (!RegExp(r'^\d{4,8}$').hasMatch(pin.trim())) {
      throw ApiException('PIN অবশ্যই ৪ থেকে ৮ সংখ্যার হতে হবে');
    }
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
      await _local.setOfflineOwnerPin(pin.trim());
      await _local.saveSession('offline-token', profile, role: 'owner');
      _api.accessToken = 'offline-token';
      role = 'owner';
      user = profile;
      await refreshAll();
      notifyListeners();
      return;
    }

    final data = await _api.verifyOtp(
      phone: phone,
      otp: otp.trim(),
      pin: pin.trim(),
      name: name,
      storeName: storeName,
    );
    final token = data['access_token'].toString();
    final profile = UserProfile.fromJson(
      Map<String, dynamic>.from(data['user'] as Map),
    );
    _api.accessToken = token;
    role = 'owner';
    await _local.saveSession(token, profile, role: 'owner');
    user = profile;
    await refreshAll();
    notifyListeners();
  }

  Future<void> ownerLoginWithPin({
    required String rawPhone,
    required String pin,
  }) async {
    final phone = normalizeBdPhone(rawPhone);
    if (!RegExp(r'^01[3-9]\d{8}$').hasMatch(phone)) {
      throw ApiException('সঠিক মোবাইল নম্বর দিন');
    }
    if (offlineMode) {
      final savedPin = await _local.getOfflineOwnerPin();
      final savedUser = await _local.getUser();
      if (savedPin == null || savedUser == null || savedUser.phone != phone) {
        throw ApiException('প্রথমে OTP দিয়ে PIN সেট করুন');
      }
      if (savedPin != pin.trim()) {
        throw ApiException('ভুল PIN! বিল্লাল-এর সঠিক PIN দিন');
      }
      role = 'owner';
      user = savedUser;
      await _local.saveSession('offline-token', savedUser, role: 'owner');
      await refreshAll();
      notifyListeners();
      return;
    }

    final data = await _api.loginWithPin(phone: phone, pin: pin.trim());
    final token = data['access_token'].toString();
    final profile = UserProfile.fromJson(
      Map<String, dynamic>.from(data['user'] as Map),
    );
    _api.accessToken = token;
    role = 'owner';
    await _local.saveSession(token, profile, role: 'owner');
    user = profile;
    await refreshAll();
    notifyListeners();
  }

  Future<void> changeOwnerPin({
    required String currentPin,
    required String newPin,
  }) async {
    if (!RegExp(r'^\d{4,8}$').hasMatch(newPin.trim())) {
      throw ApiException('নতুন PIN ৪ থেকে ৮ সংখ্যার হতে হবে');
    }
    if (offlineMode) {
      final saved = await _local.getOfflineOwnerPin();
      if (saved != null && saved != currentPin.trim()) {
        throw ApiException('বর্তমান PIN সঠিক নয়');
      }
      await _local.setOfflineOwnerPin(newPin.trim());
      return;
    }
    await _api.changePin(currentPin: currentPin.trim(), newPin: newPin.trim());
  }

  Future<void> customerLogin({
    required String rawPhone,
    required String pin,
  }) async {
    final phone = normalizeBdPhone(rawPhone);
    if (offlineMode) {
      final list = await _local.getRawCustomers();
      final match = list.where((c) => c.phone == phone && c.pinCode == pin.trim());
      if (match.isEmpty) {
        throw ApiException('মোবাইল নম্বর বা কাস্টমার PIN সঠিক নয়');
      }
      role = 'customer';
      portalCustomer = match.first;
      await _local.saveCustomerSession('offline-customer', match.first);
      await refreshCustomerPortal();
      notifyListeners();
      return;
    }

    final data = await _api.customerLogin(phone: phone, pin: pin.trim());
    final token = data['access_token'].toString();
    final cust = Customer.fromJson(
      Map<String, dynamic>.from(data['customer'] as Map),
    );
    _api.accessToken = token;
    role = 'customer';
    portalStoreName = (data['store_name'] ?? 'বিল্লাল স্টোর').toString();
    portalStorePhone = (data['store_phone'] ?? '').toString();
    portalCustomer = cust;
    await _local.saveCustomerSession(token, cust);
    await refreshCustomerPortal();
    notifyListeners();
  }

  Future<void> logout() async {
    await _local.clearSession();
    _api.accessToken = null;
    user = null;
    portalCustomer = null;
    selectedCustomer = null;
    cart.clear();
    role = 'owner';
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
        final fetchedPending = await _api.getPendingApprovals();
        products = fetchedProducts;
        customers = fetchedCustomers;
        summary = fetchedSummary;
        pendingApprovals = fetchedPending;
        await _local.saveProducts(products);
        await _local.saveRawCustomers(customers);
      }
      _syncSelectedCustomer();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> refreshCustomerPortal() async {
    loading = true;
    notifyListeners();
    try {
      if (offlineMode) {
        await _loadOfflineState();
        final id = portalCustomer?.id;
        if (id != null) {
          portalCustomer = customers.firstWhere(
            (c) => c.id == id,
            orElse: () => portalCustomer!,
          );
          final ledger = await _local.getRawLedger();
          portalEntries = ledger.where((e) => e.customerId == id).toList();
        }
      } else {
        final data = await _api.getCustomerPortalMe();
        final prods = await _api.getCustomerPortalProducts();
        portalStoreName = (data['store_name'] ?? 'বিল্লাল স্টোর').toString();
        portalStorePhone = (data['store_phone'] ?? '').toString();
        portalCustomer = Customer.fromJson(
          Map<String, dynamic>.from(data['customer'] as Map),
        );
        final list = data['entries'] as List;
        portalEntries = list
            .map((e) => LedgerEntry.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        products = prods;
      }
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
          .where((e) => !e.isPayment && !e.isRejected)
          .fold<double>(0, (s, e) => s + e.totalAmount);
      final totalPaid = entries
          .where((e) => e.isPayment && e.isApproved)
          .fold<double>(0, (s, e) => s + e.totalAmount);
      final pendingAmount = entries
          .where(
            (e) =>
                !e.isPayment &&
                (e.isPendingCustomer ||
                    e.isPendingOwner ||
                    e.isRevisionRequested),
          )
          .fold<double>(0, (s, e) => s + e.totalAmount);
      final pendingPaymentAmount = entries
          .where(
            (e) =>
                e.isPayment &&
                (e.isPendingOwner || e.isRevisionRequested),
          )
          .fold<double>(0, (s, e) => s + e.totalAmount);
      final pendingOwnerCnt = entries
          .where((e) => e.isPendingOwner || e.isRevisionRequested)
          .length;
      final pendingCustCnt = entries.where((e) => e.isPendingCustomer).length;
      final lastActivity = entries.isNotEmpty ? entries.first.createdAt : null;

      final qtyByProd = <int, double>{};
      for (final e in entries) {
        if (!e.isPayment && !e.isRejected && e.productId != null) {
          qtyByProd[e.productId!] =
              (qtyByProd[e.productId!] ?? 0) + e.quantity;
        }
      }
      final topIds = qtyByProd.keys.toList()
        ..sort((a, b) => qtyByProd[b]!.compareTo(qtyByProd[a]!));

      return Customer(
        id: c.id,
        name: c.name,
        phone: c.phone,
        whatsappPhone: normalizeWhatsappPhone(c.phone),
        telegram: c.telegram,
        preferredChannel: c.preferredChannel,
        pinCode: c.pinCode,
        address: c.address,
        note: c.note,
        totalBaki: totalBaki,
        totalPaid: totalPaid,
        dueAmount: (totalBaki - totalPaid).clamp(0, double.infinity),
        pendingAmount: pendingAmount,
        pendingPaymentAmount: pendingPaymentAmount,
        pendingOwnerCount: pendingOwnerCnt,
        pendingCustomerCount: pendingCustCnt,
        lastActivity: lastActivity,
        welcomeMessage:
            'আসসালামু আলাইকুম ${c.name}, ${user?.storeName ?? 'বিল্লাল স্টোর'}-এ আপনার হিসাব খোলা হয়েছে।\nনম্বর: ${c.phone}\nPIN: ${c.pinCode}',
        topProductIds: topIds,
      );
    }).toList()
      ..sort((a, b) => b.dueAmount.compareTo(a.dueAmount));

    pendingApprovals = ledger
        .where((e) => e.isPendingOwner || e.isRevisionRequested)
        .toList();

    final todayPrefix = DateTime.now().toIso8601String().substring(0, 10);
    final todayBaki = ledger
        .where((e) => !e.isPayment && !e.isRejected && e.createdAt.startsWith(todayPrefix))
        .fold<double>(0, (s, e) => s + e.totalAmount);
    final todayPaid = ledger
        .where((e) => e.isPayment && e.isApproved && e.createdAt.startsWith(todayPrefix))
        .fold<double>(0, (s, e) => s + e.totalAmount);
    final totalDue = customers.fold<double>(0, (s, c) => s + c.dueAmount);
    final pendingTotal =
        customers.fold<double>(0, (s, c) => s + c.pendingAmount);

    summary = DashboardSummary(
      storeName: user?.storeName ?? 'বিল্লাল স্টোর',
      totalDue: totalDue,
      pendingTotal: pendingTotal,
      pendingApprovalsCount: pendingApprovals.length,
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

  // ---- CART ACTIONS ----
  void addToCart(Product product, double quantity) {
    final idx = cart.indexWhere((c) => c.product.id == product.id);
    if (idx != -1) {
      cart[idx].quantity += quantity;
    } else {
      cart.add(CartItem(product: product, quantity: quantity));
    }
    notifyListeners();
  }

  void removeCartItemAt(int index) {
    if (index >= 0 && index < cart.length) {
      cart.removeAt(index);
      notifyListeners();
    }
  }

  void clearCart() {
    cart.clear();
    notifyListeners();
  }

  Future<void> submitCartBill({String note = ''}) async {
    if (cart.isEmpty) return;

    if (role == 'customer') {
      if (offlineMode) {
        final cust = portalCustomer!;
        final ledger = await _local.getRawLedger();
        final now = DateTime.now().toIso8601String();
        final billRef = 'B${DateTime.now().millisecondsSinceEpoch}';
        for (final item in cart) {
          ledger.insert(
            0,
            LedgerEntry(
              id: await _local.nextId(),
              customerId: cust.id,
              customerName: cust.name,
              entryType: 'baki',
              billRef: billRef,
              status: 'pending_owner',
              createdBy: 'customer',
              productId: item.product.id,
              productName: item.product.name,
              category: item.product.category,
              subcategory: item.product.subcategory,
              quantity: item.quantity,
              unitPrice: item.product.price,
              totalAmount: item.totalAmount,
              note: note.trim(),
              createdAt: now,
            ),
          );
        }
        await _local.saveRawLedger(ledger);
        cart.clear();
        await refreshCustomerPortal();
        return;
      }

      await _api.customerSubmitBill(
        items: cart
            .map((c) => {
                  'product_id': c.product.id,
                  'quantity': c.quantity,
                })
            .toList(),
        note: note,
      );
      cart.clear();
      await refreshCustomerPortal();
      return;
    }

    // Owner submitting bill
    final cust = selectedCustomer;
    if (cust == null) {
      throw ApiException('আগে কাস্টমার বাছাই করুন');
    }

    if (offlineMode) {
      final ledger = await _local.getRawLedger();
      final now = DateTime.now().toIso8601String();
      final billRef = 'B${DateTime.now().millisecondsSinceEpoch}';
      for (final item in cart) {
        ledger.insert(
          0,
          LedgerEntry(
            id: await _local.nextId(),
            customerId: cust.id,
            customerName: cust.name,
            entryType: 'baki',
            billRef: billRef,
            status: 'pending_customer',
            createdBy: 'owner',
            productId: item.product.id,
            productName: item.product.name,
            category: item.product.category,
            subcategory: item.product.subcategory,
            quantity: item.quantity,
            unitPrice: item.product.price,
            totalAmount: item.totalAmount,
            note: note.trim(),
            createdAt: now,
          ),
        );
      }
      await _local.saveRawLedger(ledger);
      cart.clear();
      await refreshAll();
      return;
    }

    await _api.submitOwnerBill(
      customerId: cust.id,
      items: cart
          .map((c) => {
                'product_id': c.product.id,
                'quantity': c.quantity,
              })
          .toList(),
      note: note,
    );
    cart.clear();
    await refreshAll();
  }

  Future<Customer> createCustomer({
    required String name,
    required String rawPhone,
    String telegram = '',
    String preferredChannel = 'whatsapp',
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
      final pin = (1000 + Random().nextInt(9000)).toString();
      final newCustomer = Customer(
        id: await _local.nextId(),
        name: name.trim(),
        phone: phone,
        whatsappPhone: normalizeWhatsappPhone(phone),
        telegram: telegram.trim(),
        preferredChannel: preferredChannel,
        pinCode: pin,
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
      telegram: telegram.trim(),
      preferredChannel: preferredChannel,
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

  Future<void> addCustomBaki({
    required Customer customer,
    required String productName,
    required double amount,
    String note = '',
  }) async {
    if (offlineMode) {
      final ledger = await _local.getRawLedger();
      ledger.insert(
        0,
        LedgerEntry(
          id: await _local.nextId(),
          customerId: customer.id,
          customerName: customer.name,
          entryType: 'baki',
          status: 'pending_customer',
          createdBy: 'owner',
          productId: null,
          productName: productName.trim(),
          category: 'অন্যান্য',
          subcategory: 'কাস্টম',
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

    await _api.submitOwnerBill(
      customerId: customer.id,
      items: [
        {'product_name': productName.trim(), 'unit_price': amount, 'quantity': 1}
      ],
      note: note,
    );
    await refreshAll();
  }

  Future<void> approveEntry(int entryId) async {
    if (offlineMode) {
      final ledger = await _local.getRawLedger();
      final idx = ledger.indexWhere((e) => e.id == entryId);
      if (idx != -1) {
        final e = ledger[idx];
        ledger[idx] = LedgerEntry(
          id: e.id,
          customerId: e.customerId,
          customerName: e.customerName,
          entryType: e.entryType,
          billRef: e.billRef,
          status: 'approved',
          createdBy: e.createdBy,
          productId: e.productId,
          productName: e.productName,
          category: e.category,
          subcategory: e.subcategory,
          quantity: e.quantity,
          unitPrice: e.unitPrice,
          totalAmount: e.totalAmount,
          note: e.note,
          createdAt: e.createdAt,
        );
        await _local.saveRawLedger(ledger);
      }
      await refreshAll();
      return;
    }
    await _api.approveEntry(entryId);
    await refreshAll();
  }

  Future<void> rejectEntry(int entryId) async {
    if (offlineMode) {
      final ledger = await _local.getRawLedger();
      final idx = ledger.indexWhere((e) => e.id == entryId);
      if (idx != -1) {
        final e = ledger[idx];
        ledger[idx] = LedgerEntry(
          id: e.id,
          customerId: e.customerId,
          customerName: e.customerName,
          entryType: e.entryType,
          billRef: e.billRef,
          status: 'rejected',
          createdBy: e.createdBy,
          productId: e.productId,
          productName: e.productName,
          category: e.category,
          subcategory: e.subcategory,
          quantity: e.quantity,
          unitPrice: e.unitPrice,
          totalAmount: e.totalAmount,
          note: e.note,
          createdAt: e.createdAt,
        );
        await _local.saveRawLedger(ledger);
      }
      await refreshAll();
      return;
    }
    await _api.rejectEntry(entryId);
    await refreshAll();
  }

  Future<void> approveBill(String billRef) async {
    if (offlineMode) {
      final ledger = await _local.getRawLedger();
      for (var i = 0; i < ledger.length; i++) {
        final e = ledger[i];
        if (e.billRef == billRef && !e.isRejected) {
          ledger[i] = LedgerEntry(
            id: e.id,
            customerId: e.customerId,
            customerName: e.customerName,
            entryType: e.entryType,
            billRef: e.billRef,
            status: 'approved',
            createdBy: e.createdBy,
            productId: e.productId,
            productName: e.productName,
            category: e.category,
            subcategory: e.subcategory,
            quantity: e.quantity,
            unitPrice: e.unitPrice,
            totalAmount: e.totalAmount,
            note: e.note,
            customerNote: '',
            createdAt: e.createdAt,
          );
        }
      }
      await _local.saveRawLedger(ledger);
      await refreshAll();
      return;
    }
    await _api.approveBill(billRef);
    await refreshAll();
  }

  Future<void> rejectBill(String billRef) async {
    if (offlineMode) {
      final ledger = await _local.getRawLedger();
      for (var i = 0; i < ledger.length; i++) {
        final e = ledger[i];
        if (e.billRef == billRef) {
          ledger[i] = LedgerEntry(
            id: e.id,
            customerId: e.customerId,
            customerName: e.customerName,
            entryType: e.entryType,
            billRef: e.billRef,
            status: 'rejected',
            createdBy: e.createdBy,
            productId: e.productId,
            productName: e.productName,
            category: e.category,
            subcategory: e.subcategory,
            quantity: e.quantity,
            unitPrice: e.unitPrice,
            totalAmount: e.totalAmount,
            note: e.note,
            customerNote: e.customerNote,
            createdAt: e.createdAt,
          );
        }
      }
      await _local.saveRawLedger(ledger);
      await refreshAll();
      return;
    }
    await _api.rejectBill(billRef);
    await refreshAll();
  }

  Future<void> editLedgerEntry({
    required int entryId,
    required String productName,
    required double quantity,
    required double unitPrice,
  }) async {
    if (offlineMode) {
      final ledger = await _local.getRawLedger();
      final idx = ledger.indexWhere((e) => e.id == entryId);
      if (idx != -1) {
        final e = ledger[idx];
        final ref = e.billRef;
        for (var i = 0; i < ledger.length; i++) {
          final cur = ledger[i];
          if (cur.id == entryId || (ref.isNotEmpty && cur.billRef == ref && !cur.isRejected)) {
            final isTarget = cur.id == entryId;
            ledger[i] = LedgerEntry(
              id: cur.id,
              customerId: cur.customerId,
              customerName: cur.customerName,
              entryType: cur.entryType,
              billRef: cur.billRef,
              status: 'pending_customer',
              createdBy: cur.createdBy,
              productId: cur.productId,
              productName: isTarget ? productName.trim() : cur.productName,
              category: cur.category,
              subcategory: cur.subcategory,
              quantity: isTarget ? quantity : cur.quantity,
              unitPrice: isTarget ? unitPrice : cur.unitPrice,
              totalAmount: isTarget ? (quantity * unitPrice) : cur.totalAmount,
              note: cur.note,
              customerNote: '',
              createdAt: cur.createdAt,
            );
          }
        }
        await _local.saveRawLedger(ledger);
      }
      await refreshAll();
      return;
    }
    await _api.editLedgerEntry(
      entryId: entryId,
      productName: productName,
      quantity: quantity,
      unitPrice: unitPrice,
    );
    await refreshAll();
  }

  Future<void> customerConfirmEntry(int entryId) async {
    if (offlineMode) {
      await approveEntry(entryId);
      await refreshCustomerPortal();
      return;
    }
    await _api.customerConfirmEntry(entryId);
    await refreshCustomerPortal();
  }

  Future<void> customerConfirmBill(String billRef) async {
    if (offlineMode) {
      await approveBill(billRef);
      await refreshCustomerPortal();
      return;
    }
    await _api.customerConfirmBill(billRef);
    await refreshCustomerPortal();
  }

  Future<void> customerRequestBillEdit({
    String? billRef,
    int? entryId,
    required String note,
  }) async {
    if (offlineMode) {
      final ledger = await _local.getRawLedger();
      for (var i = 0; i < ledger.length; i++) {
        final e = ledger[i];
        final match = (billRef != null && billRef.isNotEmpty && e.billRef == billRef) ||
            (entryId != null && e.id == entryId);
        if (match && e.isPendingCustomer) {
          ledger[i] = LedgerEntry(
            id: e.id,
            customerId: e.customerId,
            customerName: e.customerName,
            entryType: e.entryType,
            billRef: e.billRef,
            status: 'revision_requested',
            createdBy: e.createdBy,
            productId: e.productId,
            productName: e.productName,
            category: e.category,
            subcategory: e.subcategory,
            quantity: e.quantity,
            unitPrice: e.unitPrice,
            totalAmount: e.totalAmount,
            note: e.note,
            customerNote: note.trim(),
            createdAt: e.createdAt,
          );
        }
      }
      await _local.saveRawLedger(ledger);
      await refreshCustomerPortal();
      return;
    }
    if (billRef != null && billRef.isNotEmpty) {
      await _api.customerRequestBillEdit(billRef, note);
    } else if (entryId != null) {
      await _api.customerRequestEntryEdit(entryId, note);
    }
    await refreshCustomerPortal();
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
          status: 'approved',
          createdBy: 'owner',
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

  Future<void> customerSubmitPayment({
    required double amount,
    String method = 'নগদ',
    String note = '',
  }) async {
    final m = method.trim().isEmpty ? 'নগদ' : method.trim();
    final n = note.trim().isEmpty ? '$m মাধ্যমে বিল জমা দেওয়া হয়েছে' : note.trim();
    if (offlineMode) {
      final cust = portalCustomer;
      if (cust == null) return;
      final ledger = await _local.getRawLedger();
      ledger.insert(
        0,
        LedgerEntry(
          id: await _local.nextId(),
          customerId: cust.id,
          customerName: cust.name,
          entryType: 'payment',
          status: 'pending_owner',
          createdBy: 'customer',
          productId: null,
          productName: 'টাকা জমা ($m)',
          category: 'জমা',
          subcategory: m,
          quantity: 1,
          unitPrice: amount,
          totalAmount: amount,
          note: n,
          createdAt: DateTime.now().toIso8601String(),
        ),
      );
      await _local.saveRawLedger(ledger);
      await refreshCustomerPortal();
      return;
    }

    await _api.customerSubmitPayment(amount: amount, method: m, note: n);
    await refreshCustomerPortal();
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

  Future<String> uploadProductImage(
    List<int> bytes, {
    String mimeType = 'image/jpeg',
  }) async {
    if (offlineMode) {
      throw ApiException(
        'ডাটাবেজে ছবি আপলোড করতে সার্ভারের সাথে সংযুক্ত থাকুন',
      );
    }
    return _api.uploadProductImage(bytes: bytes, mimeType: mimeType);
  }

  Future<void> addProduct({
    required String name,
    required String category,
    required String subcategory,
    required double price,
    required String unit,
    String imageKey = '',
    String imageUrl = '',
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
          imageKey: imageKey.trim(),
          imageUrl: imageUrl.trim(),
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
      imageKey: imageKey.trim(),
      imageUrl: imageUrl.trim(),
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
    String? imageKey,
    String? imageUrl,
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
          imageKey: imageKey?.trim(),
          imageUrl: imageUrl?.trim(),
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
      imageKey: imageKey,
      imageUrl: imageUrl,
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
      await _local.saveSession('offline-token', updated, role: 'owner');
      user = updated;
      await refreshAll();
      return;
    }
    final updated = await _api.updateProfile(
      name: name.trim(),
      storeName: storeName.trim(),
    );
    final token = _api.accessToken ?? '';
    await _local.saveSession(token, updated, role: 'owner');
    user = updated;
    await refreshAll();
  }
}
