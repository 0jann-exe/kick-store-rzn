import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:e_commerce/app/core/theme/app_colors.dart';
import 'package:e_commerce/app/data/local/cart_local_datasource.dart';
import 'package:e_commerce/app/data/models/cart_item_model.dart';
import 'package:e_commerce/app/data/models/product_model.dart';

class CartController extends GetxController {
  // Sesi 03 & 08: Sentral Manajemen Keranjang Belanja Reaktif & Persisten NoSQL Hive CE
  final CartLocalDataSource? _localDataSource;

  CartController({CartLocalDataSource? localDataSource})
      : _localDataSource = localDataSource;

  CartLocalDataSource? get _dataSource {
    if (_localDataSource != null) return _localDataSource;
    if (Get.isRegistered<CartLocalDataSource>()) {
      return Get.find<CartLocalDataSource>();
    }
    return null;
  }

  // Daftar seluruh item di keranjang belanja
  final items = <CartItemModel>[].obs;

  // Set ID item yang dicentang untuk checkout (Selective Checkout - Sesi 11 Polish UX)
  final selectedItemIds = <String>{}.obs;

  final currencyFormatter = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  @override
  void onInit() {
    super.onInit();
    _loadCartFromStorage();
  }

  void _loadCartFromStorage() {
    final ds = _dataSource;
    if (ds != null) {
      final savedItems = ds.getCartItems();
      if (savedItems.isNotEmpty) {
        items.assignAll(savedItems);
        selectedItemIds.assignAll(savedItems.map((e) => e.id));
        return;
      }
    }
    // Jika local data source belum ada / kosong dan bukan di unit test tanpa mock, isi demo awal
    if (_localDataSource == null) {
      _seedInitialCartItems();
    }
  }

  void _seedInitialCartItems() {
    final defaultItems = [
      CartItemModel(
        id: 'shoe-01_42',
        product: const ProductModel(
          id: 'shoe-01',
          name: 'Nike Air Jordan 1 High OG',
          category: 'Basketball',
          price: 2499000,
          rating: 4.9,
          reviewCount: 312,
          imageUrl:
              'https://images.unsplash.com/photo-1552346154-21d32810aba3?auto=format&fit=crop&w=800&q=80',
          description:
              'Sepatu legendaris dengan material kulit premium, bantalan Air-Sole klasik, dan sol traksi karet tangguh.',
        ),
        selectedSize: '42',
        quantity: 1,
      ),
      CartItemModel(
        id: 'shoe-03_41',
        product: const ProductModel(
          id: 'shoe-03',
          name: 'Puma Slipstream Retro Bball',
          category: 'Casual',
          price: 1499000,
          rating: 4.7,
          reviewCount: 84,
          imageUrl:
              'https://images.unsplash.com/photo-1608231387042-66d1773070a5?auto=format&fit=crop&w=800&q=80',
          description:
              'Kembalinya siluet basket era 80-an dengan sentuhan suede lembut dan sol karet tebal.',
        ),
        selectedSize: '41',
        quantity: 1,
      ),
    ];
    items.assignAll(defaultItems);
    selectedItemIds.assignAll(defaultItems.map((e) => e.id));
    for (final item in defaultItems) {
      _dataSource?.saveCartItem(item);
    }
  }

  // Daftar item yang sedang dicentang untuk checkout
  List<CartItemModel> get selectedItems =>
      items.where((item) => selectedItemIds.contains(item.id)).toList();

  // Apakah seluruh item di keranjang sedang dicentang?
  bool get isAllSelected =>
      items.isNotEmpty && selectedItemIds.length == items.length;

  // Total jumlah pasang sepatu yang dipilih untuk checkout
  int get selectedItemCount =>
      selectedItems.fold<int>(0, (sum, item) => sum + item.quantity);

  // Total seluruh pasang sepatu di keranjang (untuk badge AppBar)
  int get totalItemCount =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);

  // Subtotal belanja (hanya menghitung item yang dicentang)
  int get subtotal =>
      selectedItems.fold<int>(0, (sum, item) => sum + item.subtotal);

  // Pajak PPN 11% dari subtotal item yang dipilih
  int get tax => (subtotal * 0.11).round();

  // Biaya kirim standar (0 jika tidak ada item yang dipilih)
  int get shippingFee => selectedItems.isEmpty ? 0 : 25000;

  // Total pembayaran akhir item yang dipilih
  int get totalAmount => subtotal + tax + shippingFee;

  // Format String Mata Uang
  String get formattedSubtotal => currencyFormatter.format(subtotal);
  String get formattedTax => currencyFormatter.format(tax);
  String get formattedShippingFee => currencyFormatter.format(shippingFee);
  String get formattedTotalAmount => currencyFormatter.format(totalAmount);

  // Tambah item ke keranjang (Async)
  Future<void> addItemAsync(ProductModel product,
      {int quantity = 1, String size = '42', bool showSnackbar = true}) async {
    final cartItemId = '${product.id}_$size';
    final existingIndex = items.indexWhere((item) => item.id == cartItemId);

    CartItemModel savedItem;
    if (existingIndex != -1) {
      items[existingIndex].quantity += quantity;
      savedItem = items[existingIndex];
      items.refresh();
    } else {
      savedItem = CartItemModel(
        id: cartItemId,
        product: product,
        selectedSize: size,
        quantity: quantity,
      );
      items.add(savedItem);
    }
    selectedItemIds.add(cartItemId);

    await _dataSource?.saveCartItem(savedItem);

    if (showSnackbar && !Get.testMode && Get.overlayContext != null) {
      Get.snackbar(
        'Keranjang Diperbarui',
        '$quantity pasang ${product.name} (Ukuran $size) ditambahkan!',
        snackPosition: SnackPosition.TOP,
        backgroundColor: AppColors.primary,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 2),
        icon: const Icon(Icons.shopping_bag_outlined, color: Colors.white),
      );
    }
  }

  // Tambah item ke keranjang (Sync Wrapper untuk UI)
  void addItem(ProductModel product, {int quantity = 1, String size = '42'}) {
    addItemAsync(product, quantity: quantity, size: size);
  }

  // Tambah kuantitas 1 item (Async)
  Future<void> increaseQuantityAsync(String cartItemId) async {
    final index = items.indexWhere((item) => item.id == cartItemId);
    if (index != -1) {
      items[index].quantity++;
      items.refresh();
      await _dataSource?.saveCartItem(items[index]);
    }
  }

  void increaseQuantity(String cartItemId) {
    increaseQuantityAsync(cartItemId);
  }

  // Kurangi kuantitas 1 item (Async)
  Future<void> decreaseQuantityAsync(String cartItemId) async {
    final index = items.indexWhere((item) => item.id == cartItemId);
    if (index != -1) {
      if (items[index].quantity > 1) {
        items[index].quantity--;
        items.refresh();
        await _dataSource?.saveCartItem(items[index]);
      } else {
        await removeItemAsync(cartItemId);
      }
    }
  }

  void decreaseQuantity(String cartItemId) {
    decreaseQuantityAsync(cartItemId);
  }

  // Hapus item dari keranjang (Async)
  Future<void> removeItemAsync(String cartItemId, {bool showSnackbar = true}) async {
    final removedItem = items.firstWhereOrNull((item) => item.id == cartItemId);
    items.removeWhere((item) => item.id == cartItemId);
    selectedItemIds.remove(cartItemId);
    await _dataSource?.removeCartItem(cartItemId);

    if (removedItem != null && showSnackbar && !Get.testMode && Get.overlayContext != null) {
      Get.snackbar(
        'Item Dihapus',
        '${removedItem.product.name} dikeluarkan dari keranjang.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF334155),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        duration: const Duration(seconds: 2),
        icon: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      );
    }
  }

  void removeItem(String cartItemId) {
    removeItemAsync(cartItemId);
  }

  // Toggle pilihan checkbox pada 1 item belanja (Selective Checkout)
  void toggleSelectItem(String cartItemId) {
    if (selectedItemIds.contains(cartItemId)) {
      selectedItemIds.remove(cartItemId);
    } else {
      selectedItemIds.add(cartItemId);
    }
  }

  // Centang semua / batalkan centang semua item
  void toggleSelectAll(bool? selectAll) {
    if (selectAll == true) {
      selectedItemIds.assignAll(items.map((item) => item.id));
    } else {
      selectedItemIds.clear();
    }
  }

  // Hapus hanya item-item yang sedang dicentang setelah checkout sukses
  Future<void> removeSelectedItemsAsync() async {
    final idsToRemove = selectedItemIds.toList();
    for (final id in idsToRemove) {
      await _dataSource?.removeCartItem(id);
    }
    items.removeWhere((item) => idsToRemove.contains(item.id));
    selectedItemIds.clear();
  }

  // Kosongkan keranjang belanja (Async)
  Future<void> clearCartAsync() async {
    items.clear();
    selectedItemIds.clear();
    await _dataSource?.clearCart();
  }

  void clearCart() {
    clearCartAsync();
  }
}