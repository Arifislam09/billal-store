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
            if (name != null && name.isNotEmpty) 'name': name,
            if (storeName != null && storeName.isNotEmpty)
              'store_name': storeName,
          }),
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

  Future<Product> createProduct({
    required String name,
    required String category,
    required String subcategory,
    required double price,
    required String unit,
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

  Future<Map<String, dynamic>> addBaki({
    required int customerId,
    int? productId,
    String? productName,
    String category = 'অন্যান্য',
    String subcategory = 'সাধারণ',
    double? unitPrice,
    double quantity = 1,
    String note = '',
  }) async {
    final res = await http
        .post(
          _uri('/baki'),
          headers: _headers,
          body: jsonEncode({
            'customer_id': customerId,
            if (productId != null) 'product_id': productId,
            if (productName != null) 'product_name': productName,
            'category': category,
            'subcategory': subcategory,
            if (unitPrice != null) 'unit_price': unitPrice,
            'quantity': quantity,
            'note': note,
          }),
        )
        .timeout(const Duration(seconds: 10));
    return Map<String, dynamic>.from(_decode(res) as Map);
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
}
