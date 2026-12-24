import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/store_models.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

class BillalApiClient {
  String baseUrl;
  String? accessToken;

  BillalApiClient({
    required this.baseUrl,
    this.accessToken,
  });

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (accessToken != null && accessToken!.isNotEmpty)
          'Authorization': 'Bearer $accessToken',
      };

  Uri _uri(String path, [Map<String, String>? query]) {
    final cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Uri.parse('$cleanBase$path').replace(queryParameters: query);
  }

  dynamic _decode(http.Response res) {
    final bodyText = utf8.decode(res.bodyBytes);
    final data = bodyText.isNotEmpty ? jsonDecode(bodyText) : null;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return data;
    }
    final detail = data is Map && data['detail'] != null
        ? data['detail'].toString()
        : 'সার্ভার ত্রুটি (${res.statusCode})';
    throw ApiException(detail, res.statusCode);
  }

  Future<Map<String, dynamic>> requestOtp(String phone) async {
    final res = await http
        .post(
          _uri('/auth/request-otp'),
          headers: _headers,
          body: jsonEncode({'phone': phone}),
        )
        .timeout(const Duration(seconds: 10));
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  Future<Map<String, dynamic>> verifyOtp({
    required String phone,
    required String otp,
    required String pin,
    String? name,
    String? storeName,
  }) async {
    final res = await http
        .post(
          _uri('/auth/verify-otp'),
          headers: _headers,
          body: jsonEncode({
            'phone': phone,
            'otp': otp,
            'pin': pin,
            if (name != null && name.isNotEmpty) 'name': name,
            if (storeName != null && storeName.isNotEmpty)
              'store_name': storeName,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  Future<Map<String, dynamic>> loginWithPin({
    required String phone,
    required String pin,
  }) async {
    final res = await http
        .post(
          _uri('/auth/login-pin'),
          headers: _headers,
          body: jsonEncode({'phone': phone, 'pin': pin}),
        )
        .timeout(const Duration(seconds: 10));
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  Future<void> changePin({
    required String currentPin,
    required String newPin,
  }) async {
    final res = await http
        .post(
          _uri('/auth/change-pin'),
          headers: _headers,
          body: jsonEncode({'current_pin': currentPin, 'new_pin': newPin}),
        )
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<Map<String, dynamic>> customerLogin({
    required String phone,
    required String pin,
  }) async {
    final res = await http
        .post(
          _uri('/auth/customer-login'),
          headers: _headers,
          body: jsonEncode({'phone': phone, 'pin': pin}),
        )
        .timeout(const Duration(seconds: 10));
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  Future<UserProfile> updateProfile({String? name, String? storeName}) async {
    final res = await http
        .patch(
          _uri('/auth/me'),
          headers: _headers,
          body: jsonEncode({
            if (name != null) 'name': name,
            if (storeName != null) 'store_name': storeName,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return UserProfile.fromJson(Map<String, dynamic>.from(_decode(res) as Map));
  }

  Future<List<Product>> getProducts() async {
    final res = await http
        .get(_uri('/products'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    final list = _decode(res) as List;
    return list
        .map((e) => Product.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<String> uploadProductImage({
    required List<int> bytes,
    String mimeType = 'image/jpeg',
  }) async {
    final b64 = base64Encode(bytes);
    final res = await http
        .post(
          _uri('/products/upload-image'),
          headers: _headers,
          body: jsonEncode({
            'data_base64': b64,
            'mime_type': mimeType,
          }),
        )
        .timeout(const Duration(seconds: 25));
    final data = Map<String, dynamic>.from(_decode(res) as Map);
    return (data['image_key'] ?? '').toString();
  }

  Future<Product> createProduct({
    required String name,
    required String category,
    required String subcategory,
    required double price,
    required String unit,
    String imageKey = '',
    String imageUrl = '',
  }) async {
    final res = await http
        .post(
          _uri('/products'),
          headers: _headers,
          body: jsonEncode({
            'name': name,
            'category': category,
            'subcategory': subcategory,
            'price': price,
            'unit': unit,
            'image_key': imageKey,
            'image_url': imageUrl,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return Product.fromJson(Map<String, dynamic>.from(_decode(res) as Map));
  }

  Future<Product> updateProduct(
    int id, {
    String? name,
    String? category,
    String? subcategory,
    double? price,
    String? unit,
    String? imageKey,
    String? imageUrl,
    bool? isActive,
  }) async {
    final res = await http
        .patch(
          _uri('/products/$id'),
          headers: _headers,
          body: jsonEncode({
            if (name != null) 'name': name,
            if (category != null) 'category': category,
            if (subcategory != null) 'subcategory': subcategory,
            if (price != null) 'price': price,
            if (unit != null) 'unit': unit,
            if (imageKey != null) 'image_key': imageKey,
            if (imageUrl != null) 'image_url': imageUrl,
            if (isActive != null) 'is_active': isActive,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return Product.fromJson(Map<String, dynamic>.from(_decode(res) as Map));
  }

  Future<void> deleteProduct(int id) async {
    final res = await http
        .delete(_uri('/products/$id'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<List<Customer>> getCustomers() async {
    final res = await http
        .get(_uri('/customers'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    final list = _decode(res) as List;
    return list
        .map((e) => Customer.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<Customer> createCustomer({
    required String name,
    required String phone,
    String telegram = '',
    String preferredChannel = 'whatsapp',
    String address = '',
    String note = '',
  }) async {
    final res = await http
        .post(
          _uri('/customers'),
          headers: _headers,
          body: jsonEncode({
            'name': name,
            'phone': phone,
            'telegram': telegram,
            'preferred_channel': preferredChannel,
            'address': address,
            'note': note,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return Customer.fromJson(Map<String, dynamic>.from(_decode(res) as Map));
  }

  Future<void> deleteCustomer(int id) async {
    final res = await http
        .delete(_uri('/customers/$id'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<Map<String, dynamic>> getCustomerLedger(int customerId) async {
    final res = await http
        .get(_uri('/customers/$customerId/ledger'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  Future<Map<String, dynamic>> submitOwnerBill({
    required int customerId,
    required List<Map<String, dynamic>> items,
    String note = '',
  }) async {
    final res = await http
        .post(
          _uri('/bills'),
          headers: _headers,
          body: jsonEncode({
            'customer_id': customerId,
            'items': items,
            'note': note,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  Future<List<LedgerEntry>> getPendingApprovals() async {
    final res = await http
        .get(_uri('/pending-approvals'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    final list = _decode(res) as List;
    return list
        .map((e) => LedgerEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> approveEntry(int entryId) async {
    final res = await http
        .post(_uri('/ledger/$entryId/approve'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<void> rejectEntry(int entryId) async {
    final res = await http
        .post(_uri('/ledger/$entryId/reject'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<void> approveBill(String billRef) async {
    final res = await http
        .post(_uri('/bills/$billRef/approve'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<void> rejectBill(String billRef) async {
    final res = await http
        .post(_uri('/bills/$billRef/reject'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<void> editLedgerEntry({
    required int entryId,
    required String productName,
    required double quantity,
    required double unitPrice,
  }) async {
    final res = await http
        .patch(
          _uri('/ledger/$entryId'),
          headers: _headers,
          body: jsonEncode({
            'product_name': productName,
            'quantity': quantity,
            'unit_price': unitPrice,
          }),
        )
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<Map<String, dynamic>> addPayment({
    required int customerId,
    required double amount,
    String note = '',
  }) async {
    final res = await http
        .post(
          _uri('/payments'),
          headers: _headers,
          body: jsonEncode({
            'customer_id': customerId,
            'amount': amount,
            'note': note,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  Future<Customer> deleteLedgerEntry(int entryId) async {
    final res = await http
        .delete(_uri('/baki/$entryId'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    final data = Map<String, dynamic>.from(_decode(res) as Map);
    return Customer.fromJson(
      Map<String, dynamic>.from(data['customer'] as Map),
    );
  }

  Future<DashboardSummary> getSummary() async {
    final res = await http
        .get(_uri('/dashboard/summary'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    return DashboardSummary.fromJson(
      Map<String, dynamic>.from(_decode(res) as Map),
    );
  }

  // Customer Portal APIs
  Future<Map<String, dynamic>> getCustomerPortalMe() async {
    final res = await http
        .get(_uri('/customer-portal/me'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  Future<List<Product>> getCustomerPortalProducts() async {
    final res = await http
        .get(_uri('/customer-portal/products'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    final list = _decode(res) as List;
    return list
        .map((e) => Product.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<Map<String, dynamic>> customerSubmitBill({
    required List<Map<String, dynamic>> items,
    String note = '',
  }) async {
    final res = await http
        .post(
          _uri('/customer-portal/bills'),
          headers: _headers,
          body: jsonEncode({'items': items, 'note': note}),
        )
        .timeout(const Duration(seconds: 10));
    return Map<String, dynamic>.from(_decode(res) as Map);
  }

  Future<void> customerConfirmEntry(int entryId) async {
    final res = await http
        .post(_uri('/customer-portal/ledger/$entryId/confirm'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<void> customerConfirmBill(String billRef) async {
    final res = await http
        .post(_uri('/customer-portal/bills/$billRef/confirm'), headers: _headers)
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<void> customerRequestBillEdit(String billRef, String note) async {
    final res = await http
        .post(
          _uri('/customer-portal/bills/$billRef/request-edit'),
          headers: _headers,
          body: jsonEncode({'note': note}),
        )
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<void> customerRequestEntryEdit(int entryId, String note) async {
    final res = await http
        .post(
          _uri('/customer-portal/ledger/$entryId/request-edit'),
          headers: _headers,
          body: jsonEncode({'note': note}),
        )
        .timeout(const Duration(seconds: 10));
    _decode(res);
  }

  Future<Map<String, dynamic>> customerSubmitPayment({
    required double amount,
    String method = 'নগদ',
    String note = '',
  }) async {
    final res = await http
        .post(
          _uri('/customer-portal/payments'),
          headers: _headers,
          body: jsonEncode({
            'amount': amount,
            'method': method,
            'note': note,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return Map<String, dynamic>.from(_decode(res) as Map);
  }
}
