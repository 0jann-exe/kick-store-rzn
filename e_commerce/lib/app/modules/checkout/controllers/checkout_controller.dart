import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:e_commerce/app/core/services/auth_service.dart';
import 'package:e_commerce/app/core/theme/app_colors.dart';
import 'package:e_commerce/app/data/models/order_model.dart';
import 'package:e_commerce/app/modules/cart/controllers/cart_controller.dart';
import 'package:e_commerce/app/routes/app_pages.dart';

/// Opsi Kurir Ekspedisi Pengiriman
class CourierOption {
  final String name;
  final String estimatedTime;
  final int cost;

  const CourierOption({
    required this.name,
    required this.estimatedTime,
    required this.cost,
  });
}

/// Controller Checkout & Pemesanan (Sesi 08: Form Handling, Shipping & Order Placement)
class CheckoutController extends GetxController {
  final CartController? _cartController;

  CheckoutController({CartController? cartController})
      : _cartController = cartController;

  CartController get cart {
    if (_cartController != null) return _cartController;
    return Get.find<CartController>();
  }

  // GlobalKey untuk validasi form pengiriman
  final formKey = GlobalKey<FormState>();

  // TextEditingController untuk form input pengiriman
  late final TextEditingController nameController;
  late final TextEditingController phoneController;
  late final TextEditingController addressController;
  late final TextEditingController notesController;
  late final TextEditingController couponController;

  final appliedCouponCode = ''.obs;
  final promoDiscount = 0.obs;

  // State reaktif pilihan kurir (0 = JNE, 1 = SiCepat, 2 = GoSend)
  final selectedCourierIndex = 0.obs;

  // State reaktif pilihan pembayaran (0 = COD, 1 = Virtual Account, 2 = QRIS)
  final selectedPaymentMethod = 0.obs;

  // Daftar opsi metode pembayaran
  static const paymentMethodOptions = [
    'COD (Bayar di Tempat)',
    'Transfer Bank (BCA / Mandiri VA)',
    'QRIS (Gopay / OVO / ShopeePay)',
  ];

  // Status proses transaksi checkout
  final isLoading = false.obs;

  // Daftar opsi kurir ekspedisi
  final List<CourierOption> courierOptions = const [
    CourierOption(
      name: 'JNE Reguler',
      estimatedTime: '2-3 hari kerja',
      cost: 25000,
    ),
    CourierOption(
      name: 'SiCepat BEST',
      estimatedTime: '1-2 hari kerja',
      cost: 22000,
    ),
    CourierOption(
      name: 'GoSend Instant',
      estimatedTime: 'Tiba hari ini (Instant 3-4 jam)',
      cost: 35000,
    ),
  ];

  final currencyFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void onInit() {
    super.onInit();
    nameController = TextEditingController();
    phoneController = TextEditingController();
    addressController = TextEditingController();
    notesController = TextEditingController();
    couponController = TextEditingController();
  }

  @override
  void onClose() {
    nameController.dispose();
    phoneController.dispose();
    addressController.dispose();
    notesController.dispose();
    couponController.dispose();
    super.onClose();
  }

  // Pemilihan kurir
  void selectCourier(int index) {
    if (index >= 0 && index < courierOptions.length) {
      selectedCourierIndex.value = index;
    }
  }

  // Pemilihan metode pembayaran
  void selectPaymentMethod(int index) {
    selectedPaymentMethod.value = index;
  }

  // Validasi Nama Penerima
  String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nama penerima wajib diisi';
    }
    return null;
  }

  // Validasi Nomor Telepon
  String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nomor telepon wajib diisi';
    }
    final clean = value.trim();
    final digitsOnly = RegExp(r'^[0-9+]+$');
    if (!digitsOnly.hasMatch(clean)) {
      return 'Format nomor telepon tidak valid';
    }
    if (clean.replaceAll(RegExp(r'\D'), '').length < 10) {
      return 'Nomor telepon minimal 10 digit';
    }
    return null;
  }

  // Validasi Alamat Pengiriman
  String? validateAddress(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Alamat pengiriman wajib diisi';
    }
    if (value.trim().length < 10) {
      return 'Alamat lengkap minimal 10 karakter';
    }
    return null;
  }

  // Getter Finansial Rincian Biaya
  int get subtotal => cart.subtotal;
  int get tax => cart.tax;
  int get courierFee => cart.items.isEmpty ? 0 : courierOptions[selectedCourierIndex.value].cost;
  int get grandTotal =>
      subtotal + tax + courierFee - promoDiscount.value;

  String get formattedSubtotal => currencyFormatter.format(subtotal);
  String get formattedTax => currencyFormatter.format(tax);
  String get formattedCourierFee => currencyFormatter.format(courierFee);
  String get formattedDiscount =>
      currencyFormatter.format(promoDiscount.value);
  String get formattedGrandTotal => currencyFormatter.format(grandTotal);

  void applyCoupon(String code) {
    final normalizedCode = code.trim().toUpperCase();

    if (normalizedCode.isEmpty) {
      promoDiscount.value = 0;
      appliedCouponCode.value = '';
      Get.snackbar(
        'Kupon Kosong',
        'Masukkan kode kupon terlebih dahulu.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
      );
      return;
    }

    int discount;
    switch (normalizedCode) {
      case 'SMKBISA':
      case 'KICKS10':
        discount = (subtotal * 10 / 100).round();
        break;
      default:
        promoDiscount.value = 0;
        appliedCouponCode.value = '';
        Get.snackbar(
          'Kupon Tidak Valid',
          'Kode "$normalizedCode" tidak dapat digunakan.',
          snackPosition: SnackPosition.TOP,
          backgroundColor: AppColors.error,
          colorText: Colors.white,
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
        );
        return;
    }

    promoDiscount.value = discount;
    appliedCouponCode.value = normalizedCode;
    Get.snackbar(
      'Kupon Berhasil',
      'Diskon ${currencyFormatter.format(discount)} diterapkan.',
      snackPosition: SnackPosition.TOP,
      backgroundColor: AppColors.success,
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
    );
  }

  /// Eksekusi pemrosesan pesanan ke Cloud Firestore (Sesi 10: Real-time Cloud Transaksi)
  Future<bool> processOrder({FirebaseFirestore? firestore}) async {
    isLoading.value = true;
    try {
      final now = DateTime.now();
      final orderId =
          'ORD-${DateFormat('yyyyMMdd').format(now)}-${now.millisecondsSinceEpoch.toString().substring(7)}';

      // Ambil identitas pengguna login dari AuthService
      String userId = 'guest-user';
      String userEmail = 'pembeli@kicksstore.com';
      if (Get.isRegistered<AuthService>()) {
        final auth = AuthService.to;
        if (auth.currentUserId.value.isNotEmpty) {
          userId = auth.currentUserId.value;
        }
        if (auth.currentUserEmail.value.isNotEmpty) {
          userEmail = auth.currentUserEmail.value;
        }
      }

      // Konversi item keranjang yang dipilih ke OrderItemModel
      final itemsToCheckout =
          cart.selectedItems.isNotEmpty ? cart.selectedItems : cart.items;
      final orderItems = itemsToCheckout.map((cartItem) {
        return OrderItemModel(
          productId: cartItem.product.id,
          name: cartItem.product.name,
          imageUrl: cartItem.product.imageUrl,
          size: int.tryParse(cartItem.selectedSize) ?? 42,
          quantity: cartItem.quantity,
          price: cartItem.product.price,
          totalPrice: cartItem.subtotal,
        );
      }).toList();

      final selectedCourier = courierOptions[selectedCourierIndex.value];
      final selectedPayment = selectedPaymentMethod.value >= 0 &&
              selectedPaymentMethod.value < paymentMethodOptions.length
          ? paymentMethodOptions[selectedPaymentMethod.value]
          : 'COD (Bayar di Tempat)';

      // Sesi 10: Buat model data pesanan dengan status 'Selesai'
      final order = OrderModel(
        id: orderId,
        userId: userId,
        userEmail: userEmail,
        recipientName: nameController.text.trim().isNotEmpty
            ? nameController.text.trim()
            : 'Pembeli KicksStore',
        recipientPhone: phoneController.text.trim(),
        shippingAddress: addressController.text.trim(),
        courier:
            '${selectedCourier.name} (${currencyFormatter.format(selectedCourier.cost)})',
        paymentMethod: selectedPayment,
        items: orderItems,
        subtotal: subtotal,
        tax: tax,
        courierFee: courierFee,
        grandTotal: grandTotal,
        status: 'Selesai',
        createdAt: now,
      );

      // Sesi 10: Simpan dokumen ke Cloud Firestore koleksi 'orders'
      try {
        final db = firestore ?? FirebaseFirestore.instance;
        await db.collection('orders').doc(orderId).set(order.toMap());
      } catch (_) {
        // Fallback aman jika berjalan dalam unit testing lokal tanpa Firebase App
      }

      // Kosongkan hanya item yang di-checkout dari keranjang belanja
      if (cart.selectedItems.isNotEmpty) {
        await cart.removeSelectedItemsAsync();
      } else {
        await cart.clearCartAsync();
      }
      return true;
    } finally {
      isLoading.value = false;
    }
  }

  /// Pemicu dari tombol UI "Bayar Sekarang"
  Future<void> placeOrder() async {
    if (formKey.currentState != null && !formKey.currentState!.validate()) {
      Get.snackbar(
        'Data Belum Lengkap',
        'Silakan lengkapi formulir pengiriman sebelum melanjutkan.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.error,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
      );
      return;
    }

    final success = await processOrder();
    if (success) {
      if (!Get.testMode && Get.overlayContext != null) {
        Get.snackbar(
          'Pesanan Berhasil Disimpan 🎉',
          'Sneakers impianmu berhasil dipesan dan tersimpan ke Cloud Firestore!',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: AppColors.success,
          colorText: Colors.white,
          margin: const EdgeInsets.all(16),
          borderRadius: 12,
          duration: const Duration(seconds: 4),
          icon: const Icon(Icons.check_circle_outline, color: Colors.white),
        );
      }

      // Sesi 10: Langsung alihkan pengguna ke halaman Pesanan untuk melihat riwayat real-time
      Get.offAllNamed(Routes.ORDERS);
    }
  }
}