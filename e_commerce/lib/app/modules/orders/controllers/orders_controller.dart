import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';

import 'package:e_commerce/app/core/services/auth_service.dart';
import 'package:e_commerce/app/data/models/order_model.dart';

/// ViewModel Riwayat Pesanan Pengguna (Sesi 10: Real-time Cloud Firestore)
class OrdersController extends GetxController {
  // Daftar filter status pesanan
  static const filterTabs = ['Semua', 'Diproses', 'Dikirim', 'Selesai'];

  // State reaktif
  final orders = <OrderModel>[].obs;
  final isLoading = true.obs;
  final selectedTab = 0.obs;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ordersSubscription;

  @override
  void onInit() {
    super.onInit();
    initOrderStream();
  }

  @override
  void onClose() {
    // SANGAT PENTING: Membatalkan langganan stream saat controller dihancurkan.
    // Jika tidak dibatalkan, listener akan tetap aktif di memori (memory leak / zombie listener) dan memboroskan kuota/baterai.
    _ordersSubscription?.cancel();
    super.onClose();
  }

  /// Inisialisasi real-time stream pesanan dari Cloud Firestore
  void initOrderStream({FirebaseFirestore? firestore, String? userId}) {
    isLoading.value = true;
    try {
      final db = firestore ?? FirebaseFirestore.instance;
      String currentUserId = userId ?? '';
      if (currentUserId.isEmpty && Get.isRegistered<AuthService>()) {
        currentUserId = AuthService.to.currentUserId.value;
      }

      if (currentUserId.isEmpty) {
        isLoading.value = false;
        return;
      }

      // Sesi 10: Rantai Alur Mendengarkan Data Real-Time Cloud Firestore
      _ordersSubscription = db
          // 1. collection('orders'):
          // Menunjuk ke wadah/folder koleksi 'orders' di Cloud Firestore tempat semua nota transaksi belanja disimpan.
          .collection('orders')
          // 2. where('userId', isEqualTo: currentUserId):
          // Memfilter dokumen agar pengguna hanya menerima transaksi miliknya sendiri (keamanan & privasi data).
          .where('userId', isEqualTo: currentUserId)
          // 3. snapshots():
          // Membuka pipa aliran data (Stream) real-time. Setiap kali ada pesanan baru masuk atau status berubah di cloud,
          // Firestore akan langsung memancarkan paket data terbaru (QuerySnapshot) tanpa perlu refresh manual.
          .snapshots()
          // 4. listen(...):
          // Mendaftarkan fungsi pendengar (listener callback) yang bereaksi seketika saat snapshot data tiba dari awan.
          .listen(
            (snapshot) {
              // 5. snapshot.docs.map(...):
              // Mengubah setiap dokumen mentah dari Firestore menjadi objek Dart (OrderModel) yang aman (type-safe).
              final fetched = snapshot.docs.map((doc) {
                return OrderModel.fromMap(doc.data(), doc.id);
              }).toList();

              // 6. fetched.sort(...):
              // Mengurutkan pesanan terbaru di paling atas secara lokal di memori HP (menghindari error composite index di server).
              fetched.sort((a, b) => b.createdAt.compareTo(a.createdAt));

              // 7. orders.assignAll(fetched):
              // Mengupdate list reaktif GetX sehingga widget OrdersView yang dibungkus Obx langsung me-render ulang tampilannya.
              orders.assignAll(fetched);
              isLoading.value = false;
            },
            onError: (_) {
              isLoading.value = false;
            },
          );
    } catch (_) {
      // Fallback aman untuk unit testing lingkungan lokal tanpa Firebase App
      isLoading.value = false;
    }
  }

  /// Ubah tab filter pesanan aktif
  void selectTab(int index) {
    selectedTab.value = index;
  }

  /// Daftar pesanan terfilter berdasarkan tab aktif
  List<OrderModel> get filteredOrders {
    if (selectedTab.value == 0) {
      return orders;
    }
    final targetStatus = filterTabs[selectedTab.value];
    return orders
        .where(
          (order) => order.status.toLowerCase() == targetStatus.toLowerCase(),
        )
        .toList();
  }
}