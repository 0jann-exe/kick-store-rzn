import 'package:intl/intl.dart';

/// Model Data Item Pesanan dalam Transaksi Cloud Firestore (Sesi 10)
class OrderItemModel {
  final String productId;
  final String name;
  final String imageUrl;
  final int size;
  final int quantity;
  final int price;
  final int totalPrice;

  const OrderItemModel({
    required this.productId,
    required this.name,
    required this.imageUrl,
    required this.size,
    required this.quantity,
    required this.price,
    required this.totalPrice,
  });

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'name': name,
      'imageUrl': imageUrl,
      'size': size,
      'quantity': quantity,
      'price': price,
      'totalPrice': totalPrice,
    };
  }

  factory OrderItemModel.fromMap(Map<String, dynamic> map) {
    return OrderItemModel(
      productId: map['productId'] as String? ?? '',
      name: map['name'] as String? ?? 'Sepatu Sneakers',
      imageUrl: map['imageUrl'] as String? ?? '',
      size: (map['size'] as num?)?.toInt() ?? 42,
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      price: (map['price'] as num?)?.toInt() ?? 0,
      totalPrice: (map['totalPrice'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Model Data Pesanan Cloud Firestore (Sesi 10: Real-time Cloud Transaksi)
class OrderModel {
  final String id;
  final String userId;
  final String userEmail;
  final String recipientName;
  final String recipientPhone;
  final String shippingAddress;
  final String courier;
  final String paymentMethod;
  final List<OrderItemModel> items;
  final int subtotal;
  final int tax;
  final int courierFee;
  final int grandTotal;
  final String status;
  final DateTime createdAt;

  const OrderModel({
    required this.id,
    required this.userId,
    required this.userEmail,
    required this.recipientName,
    required this.recipientPhone,
    required this.shippingAddress,
    required this.courier,
    required this.paymentMethod,
    required this.items,
    required this.subtotal,
    required this.tax,
    required this.courierFee,
    required this.grandTotal,
    this.status = 'Selesai',
    required this.createdAt,
  });

  /// Format rupiah untuk total belanja
  String get formattedGrandTotal {
    try {
      return NumberFormat.currency(
        locale: 'id_ID',
        symbol: 'Rp ',
        decimalDigits: 0,
      ).format(grandTotal);
    } catch (_) {
      return 'Rp ${grandTotal.toStringAsFixed(0)}';
    }
  }

  /// Format tanggal ramah pengguna (contoh: 16 Nov 2026, 14:30)
  String get formattedDate {
    try {
      return DateFormat('dd MMM yyyy, HH:mm', 'id_ID').format(createdAt);
    } catch (_) {
      // Fallback aman jika locale id_ID belum diinisialisasi (misal di widget/unit test)
      return DateFormat('dd MMM yyyy, HH:mm').format(createdAt);
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userEmail': userEmail,
      'recipientName': recipientName,
      'recipientPhone': recipientPhone,
      'shippingAddress': shippingAddress,
      'courier': courier,
      'paymentMethod': paymentMethod,
      'items': items.map((i) => i.toMap()).toList(),
      'subtotal': subtotal,
      'tax': tax,
      'courierFee': courierFee,
      'grandTotal': grandTotal,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory OrderModel.fromMap(Map<String, dynamic> map, [String? docId]) {
    DateTime parsedDate;
    final rawDate = map['createdAt'];
    if (rawDate != null) {
      try {
        // Mendukung Firestore Timestamp via dynamic method call toDate() jika objek Timestamp
        if (rawDate.runtimeType.toString() == 'Timestamp' ||
            rawDate.toString().contains('Timestamp')) {
          parsedDate = (rawDate as dynamic).toDate() as DateTime;
        } else if (rawDate is String) {
          parsedDate = DateTime.parse(rawDate);
        } else if (rawDate is int) {
          parsedDate = DateTime.fromMillisecondsSinceEpoch(rawDate);
        } else {
          parsedDate = DateTime.now();
        }
      } catch (_) {
        parsedDate = DateTime.now();
      }
    } else {
      parsedDate = DateTime.now();
    }

    final rawItems = map['items'];
    List<OrderItemModel> parsedItems = [];
    if (rawItems is List) {
      parsedItems = rawItems
          .map((item) =>
              OrderItemModel.fromMap(Map<String, dynamic>.from(item as Map)))
          .toList();
    }

    return OrderModel(
      id: docId ?? (map['id'] as String? ?? ''),
      userId: map['userId'] as String? ?? '',
      userEmail: map['userEmail'] as String? ?? '',
      recipientName: map['recipientName'] as String? ?? 'Pembeli KicksStore',
      recipientPhone: map['recipientPhone'] as String? ?? '',
      shippingAddress: map['shippingAddress'] as String? ?? '',
      courier: map['courier'] as String? ?? '',
      paymentMethod: map['paymentMethod'] as String? ?? '',
      items: parsedItems,
      subtotal: (map['subtotal'] as num?)?.toInt() ?? 0,
      tax: (map['tax'] as num?)?.toInt() ?? 0,
      courierFee: (map['courierFee'] as num?)?.toInt() ?? 0,
      grandTotal: (map['grandTotal'] as num?)?.toInt() ?? 0,
      status: map['status'] as String? ?? 'Selesai',
      createdAt: parsedDate,
    );
  }
}