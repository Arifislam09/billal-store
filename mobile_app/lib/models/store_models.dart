/// Data models for Billal Store (বিল্লাল স্টোর).

class UserProfile {
  final int id;
  final String phone;
  final String name;
  final String storeName;

  const UserProfile({
    required this.id,
    required this.phone,
    required this.name,
    required this.storeName,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: (json['id'] as num?)?.toInt() ?? 1,
      phone: (json['phone'] ?? '').toString(),
      name: (json['name'] ?? 'বিল্লাল').toString(),
      storeName: (json['store_name'] ?? 'বিল্লাল স্টোর').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'phone': phone,
        'name': name,
        'store_name': storeName,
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
  final bool isActive;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.subcategory,
    required this.price,
    required this.unit,
    this.imageKey = '',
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
      isActive: isActive ?? this.isActive,
    );
  }
}

class Customer {
  final int id;
  final String name;
  final String phone;
  final String whatsappPhone;
  final String address;
  final String note;
  final double totalBaki;
  final double totalPaid;
  final double dueAmount;
  final String? lastActivity;

  const Customer({
    required this.id,
    required this.name,
    required this.phone,
    required this.whatsappPhone,
    this.address = '',
    this.note = '',
    this.totalBaki = 0,
    this.totalPaid = 0,
    this.dueAmount = 0,
    this.lastActivity,
  });

  factory Customer.fromJson(Map<String, dynamic> json) {
    final phone = (json['phone'] ?? '').toString();
    return Customer(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      phone: phone,
      whatsappPhone:
          (json['whatsapp_phone'] ?? normalizeWhatsappPhone(phone)).toString(),
      address: (json['address'] ?? '').toString(),
      note: (json['note'] ?? '').toString(),
      totalBaki: (json['total_baki'] as num?)?.toDouble() ?? 0,
      totalPaid: (json['total_paid'] as num?)?.toDouble() ?? 0,
      dueAmount: (json['due_amount'] as num?)?.toDouble() ?? 0,
      lastActivity: json['last_activity']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'whatsapp_phone': whatsappPhone,
        'address': address,
        'note': note,
        'total_baki': totalBaki,
        'total_paid': totalPaid,
        'due_amount': dueAmount,
        'last_activity': lastActivity,
      };
}

class LedgerEntry {
  final int id;
  final int customerId;
  final String entryType; // 'baki' or 'payment'
  final int? productId;
  final String productName;
  final String category;
  final String subcategory;
  final double quantity;
  final double unitPrice;
  final double totalAmount;
  final String note;
  final String createdAt;

  const LedgerEntry({
    required this.id,
    required this.customerId,
    required this.entryType,
    this.productId,
    required this.productName,
    required this.category,
    required this.subcategory,
    required this.quantity,
    required this.unitPrice,
    required this.totalAmount,
    this.note = '',
    required this.createdAt,
  });

  bool get isPayment => entryType == 'payment';

  factory LedgerEntry.fromJson(Map<String, dynamic> json) {
    return LedgerEntry(
      id: (json['id'] as num).toInt(),
      customerId: (json['customer_id'] as num).toInt(),
      entryType: (json['entry_type'] ?? 'baki').toString(),
      productId: (json['product_id'] as num?)?.toInt(),
      productName: (json['product_name'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      subcategory: (json['subcategory'] ?? '').toString(),
      quantity: (json['quantity'] as num?)?.toDouble() ?? 1,
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0,
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0,
      note: (json['note'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'customer_id': customerId,
        'entry_type': entryType,
        'product_id': productId,
        'product_name': productName,
        'category': category,
        'subcategory': subcategory,
        'quantity': quantity,
        'unit_price': unitPrice,
        'total_amount': totalAmount,
        'note': note,
        'created_at': createdAt,
      };
}

class DashboardSummary {
  final String storeName;
  final double totalDue;
  final double todayBaki;
  final double todayPaid;
  final int customersWithDue;
  final int totalCustomers;
  final int totalProducts;

  const DashboardSummary({
    required this.storeName,
    required this.totalDue,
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
