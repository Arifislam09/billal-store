/// Data models for Billal Store (বিল্লাল স্টোর).

class UserProfile {
  final int id;
  final String phone;
  final String name;
  final String storeName;
  final bool hasPin;

  const UserProfile({
    required this.id,
    required this.phone,
    required this.name,
    required this.storeName,
    this.hasPin = true,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: (json['id'] as num?)?.toInt() ?? 1,
      phone: (json['phone'] ?? '').toString(),
      name: (json['name'] ?? 'বিল্লাল').toString(),
      storeName: (json['store_name'] ?? 'বিল্লাল স্টোর').toString(),
      hasPin: json['has_pin'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'phone': phone,
        'name': name,
        'store_name': storeName,
        'has_pin': hasPin,
      };
}

class Product {
  final int id;
  final String name;
  final String category;
  final String subcategory;
  final double price;
  final String unit;
  final String imageKey;
  final String imageUrl;
  final bool isActive;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.subcategory,
    required this.price,
    required this.unit,
    this.imageKey = '',
    this.imageUrl = '',
    this.isActive = true,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? 'অন্যান্য').toString(),
      subcategory: (json['subcategory'] ?? 'সাধারণ').toString(),
      price: (json['price'] as num).toDouble(),
      unit: (json['unit'] ?? 'পিস').toString(),
      imageKey: (json['image_key'] ?? '').toString(),
      imageUrl: (json['image_url'] ?? '').toString(),
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'subcategory': subcategory,
        'price': price,
        'unit': unit,
        'image_key': imageKey,
        'image_url': imageUrl,
        'is_active': isActive,
      };

  Product copyWith({
    int? id,
    String? name,
    String? category,
    String? subcategory,
    double? price,
    String? unit,
    String? imageKey,
    String? imageUrl,
    bool? isActive,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      subcategory: subcategory ?? this.subcategory,
      price: price ?? this.price,
      unit: unit ?? this.unit,
      imageKey: imageKey ?? this.imageKey,
      imageUrl: imageUrl ?? this.imageUrl,
      isActive: isActive ?? this.isActive,
    );
  }
}

class Customer {
  final int id;
  final String name;
  final String phone;
  final String whatsappPhone;
  final String telegram;
  final String preferredChannel;
  final String pinCode;
  final String address;
  final String note;
  final double totalBaki;
  final double totalPaid;
  final double dueAmount;
  final double pendingAmount;
  final double pendingPaymentAmount;
  final int pendingOwnerCount;
  final int pendingCustomerCount;
  final String? lastActivity;
  final String welcomeMessage;
  final List<int> topProductIds;

  const Customer({
    required this.id,
    required this.name,
    required this.phone,
    required this.whatsappPhone,
    this.telegram = '',
    this.preferredChannel = 'whatsapp',
    this.pinCode = '',
    this.address = '',
    this.note = '',
    this.totalBaki = 0,
    this.totalPaid = 0,
    this.dueAmount = 0,
    this.pendingAmount = 0,
    this.pendingPaymentAmount = 0,
    this.pendingOwnerCount = 0,
    this.pendingCustomerCount = 0,
    this.lastActivity,
    this.welcomeMessage = '',
    this.topProductIds = const [],
  });

  factory Customer.fromJson(Map<String, dynamic> json) {
    final phone = (json['phone'] ?? '').toString();
    final rawTop = json['top_product_ids'] as List? ?? const [];
    return Customer(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      phone: phone,
      whatsappPhone:
          (json['whatsapp_phone'] ?? normalizeWhatsappPhone(phone)).toString(),
      telegram: (json['telegram'] ?? '').toString(),
      preferredChannel: (json['preferred_channel'] ?? 'whatsapp').toString(),
      pinCode: (json['pin_code'] ?? '').toString(),
      address: (json['address'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
      totalBaki: (json['total_baki'] as num?)?.toDouble() ?? 0,
      totalPaid: (json['total_paid'] as num?)?.toDouble() ?? 0,
      dueAmount: (json['due_amount'] as num?)?.toDouble() ?? 0,
      pendingAmount: (json['pending_amount'] as num?)?.toDouble() ?? 0,
      pendingPaymentAmount:
          (json['pending_payment_amount'] as num?)?.toDouble() ?? 0,
      pendingOwnerCount:
          (json['pending_owner_count'] as num?)?.toInt() ?? 0,
      pendingCustomerCount:
          (json['pending_customer_count'] as num?)?.toInt() ?? 0,
      lastActivity: json['last_activity']?.toString(),
      welcomeMessage: (json['welcome_message'] ?? '').toString(),
      topProductIds: rawTop.map((e) => (e as num).toInt()).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'whatsapp_phone': whatsappPhone,
        'telegram': telegram,
        'preferred_channel': preferredChannel,
        'pin_code': pinCode,
        'address': address,
        'note': note,
        'total_baki': totalBaki,
        'total_paid': totalPaid,
        'due_amount': dueAmount,
        'pending_amount': pendingAmount,
        'pending_payment_amount': pendingPaymentAmount,
        'pending_owner_count': pendingOwnerCount,
        'pending_customer_count': pendingCustomerCount,
        'last_activity': lastActivity,
        'welcome_message': welcomeMessage,
        'top_product_ids': topProductIds,
      };
}

class LedgerEntry {
  final int id;
  final int customerId;
  final String customerName;
  final String entryType; // 'baki' or 'payment'
  final String billRef;
  final String status; // 'pending_customer', 'pending_owner', 'approved', 'rejected'
  final String createdBy; // 'owner' or 'customer'
  final int? productId;
  final String productName;
  final String category;
  final String subcategory;
  final double quantity;
  final double unitPrice;
  final double totalAmount;
  final String note;
  final String customerNote;
  final String createdAt;

  const LedgerEntry({
    required this.id,
    required this.customerId,
    this.customerName = '',
    required this.entryType,
    this.billRef = '',
    this.status = 'approved',
    this.createdBy = 'owner',
    this.productId,
    required this.productName,
    required this.category,
    required this.subcategory,
    required this.quantity,
    required this.unitPrice,
    required this.totalAmount,
    this.note = '',
    this.customerNote = '',
    required this.createdAt,
  });

  bool get isPayment => entryType == 'payment';
  bool get isApproved => status == 'approved';
  bool get isPendingCustomer => status == 'pending_customer';
  bool get isPendingOwner => status == 'pending_owner';
  bool get isRevisionRequested => status == 'revision_requested';
  bool get isRejected => status == 'rejected';

  factory LedgerEntry.fromJson(Map<String, dynamic> json) {
    return LedgerEntry(
      id: (json['id'] as num).toInt(),
      customerId: (json['customer_id'] as num).toInt(),
      customerName: (json['customer_name'] ?? '').toString(),
      entryType: (json['entry_type'] ?? 'baki').toString(),
      billRef: (json['bill_ref'] ?? '').toString(),
      status: (json['status'] ?? 'approved').toString(),
      createdBy: (json['created_by'] ?? 'owner').toString(),
      productId: (json['product_id'] as num?)?.toInt(),
      productName: (json['product_name'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      subcategory: (json['subcategory'] ?? '').toString(),
      quantity: (json['quantity'] as num?)?.toDouble() ?? 1,
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0,
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0,
      note: (json['note'] ?? '').toString(),
      customerNote: (json['customer_note'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'customer_id': customerId,
        'customer_name': customerName,
        'entry_type': entryType,
        'bill_ref': billRef,
        'status': status,
        'created_by': createdBy,
        'product_id': productId,
        'product_name': productName,
        'category': category,
        'subcategory': subcategory,
        'quantity': quantity,
        'unit_price': unitPrice,
        'total_amount': totalAmount,
        'note': note,
        'customer_note': customerNote,
        'created_at': createdAt,
      };
}

class BillGroup {
  final String key;
  final String billRef;
  final int customerId;
  final String customerName;
  final String entryType;
  final String createdAt;
  final List<LedgerEntry> items;

  BillGroup({
    required this.key,
    required this.billRef,
    required this.customerId,
    required this.customerName,
    required this.entryType,
    required this.createdAt,
    required this.items,
  });

  bool get isPayment => entryType == 'payment';

  double get totalAmount => items
      .where((e) => !e.isRejected)
      .fold<double>(0, (s, e) => s + e.totalAmount);

  String get status {
    final sts = items.map((e) => e.status).toSet();
    if (sts.contains('revision_requested')) return 'revision_requested';
    if (sts.contains('pending_owner')) return 'pending_owner';
    if (sts.contains('pending_customer')) return 'pending_customer';
    if (sts.contains('approved')) return 'approved';
    return 'rejected';
  }

  String get customerNote {
    for (final e in items) {
      if (e.customerNote.isNotEmpty) return e.customerNote;
    }
    return '';
  }
}

List<BillGroup> groupEntriesIntoBills(List<LedgerEntry> entries) {
  final list = <BillGroup>[];
  final map = <String, BillGroup>{};
  for (final e in entries) {
    final key = e.billRef.isNotEmpty ? e.billRef : 'SINGLE_${e.id}';
    final existing = map[key];
    if (existing == null) {
      final group = BillGroup(
        key: key,
        billRef: e.billRef,
        customerId: e.customerId,
        customerName: e.customerName,
        entryType: e.entryType,
        createdAt: e.createdAt,
        items: [e],
      );
      map[key] = group;
      list.add(group);
    } else {
      existing.items.add(e);
    }
  }
  return list;
}

List<Product> sortProductsForCustomer(
  List<Product> products,
  List<int> topProductIds,
) {
  if (topProductIds.isEmpty) return products;
  final rank = <int, int>{};
  for (var i = 0; i < topProductIds.length; i++) {
    rank[topProductIds[i]] = i;
  }
  final copy = List<Product>.from(products);
  copy.sort((a, b) {
    final ra = rank[a.id] ?? 999999;
    final rb = rank[b.id] ?? 999999;
    return ra.compareTo(rb);
  });
  return copy;
}

class CartItem {
  final Product product;
  double quantity;

  CartItem({required this.product, required this.quantity});

  double get totalAmount => product.price * quantity;
}

class DashboardSummary {
  final String storeName;
  final double totalDue;
  final double pendingTotal;
  final int pendingApprovalsCount;
  final double todayBaki;
  final double todayPaid;
  final int customersWithDue;
  final int totalCustomers;
  final int totalProducts;

  const DashboardSummary({
    required this.storeName,
    required this.totalDue,
    this.pendingTotal = 0,
    this.pendingApprovalsCount = 0,
    required this.todayBaki,
    required this.todayPaid,
    required this.customersWithDue,
    required this.totalCustomers,
    required this.totalProducts,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      storeName: (json['store_name'] ?? 'বিল্লাল স্টোর').toString(),
      totalDue: (json['total_due'] as num?)?.toDouble() ?? 0,
      pendingTotal: (json['pending_total'] as num?)?.toDouble() ?? 0,
      pendingApprovalsCount:
          (json['pending_approvals_count'] as num?)?.toInt() ?? 0,
      todayBaki: (json['today_baki'] as num?)?.toDouble() ?? 0,
      todayPaid: (json['today_paid'] as num?)?.toDouble() ?? 0,
      customersWithDue: (json['customers_with_due'] as num?)?.toInt() ?? 0,
      totalCustomers: (json['total_customers'] as num?)?.toInt() ?? 0,
      totalProducts: (json['total_products'] as num?)?.toInt() ?? 0,
    );
  }
}

String normalizeBdPhone(String raw) {
  var digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('880') && digits.length == 13) {
    digits = '0${digits.substring(3)}';
  } else if (digits.startsWith('1') && digits.length == 10) {
    digits = '0$digits';
  }
  return digits;
}

String normalizeWhatsappPhone(String raw) {
  final digits = raw.replaceAll(RegExp(r'\D'), '');
  if (digits.startsWith('01') && digits.length == 11) {
    return '88$digits';
  }
  if (digits.startsWith('8801') && digits.length == 13) {
    return digits;
  }
  return digits;
}

String formatTaka(double amount) {
  if (amount == amount.roundToDouble()) {
    return '${amount.toInt()} ৳';
  }
  return '${amount.toStringAsFixed(2)} ৳';
}
