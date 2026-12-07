import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../components/custom_dialog.dart';
import '../../sales_module/shared/sales_ui.dart';
import '../models/quotation.dart';
import '../providers/quotation_provider.dart';
import '../views/quotation_keputusan_sheet.dart';

/// VERSI 76: jumlah quotation menunggu approval (badge menu Approval Quotation di beranda).
class QuotationBadge {
  QuotationBadge._();

  static final menunggu = 0.obs;

  static Future<void> muat() async {
    try {
      final r = await QuotationProvider.baru().getJumlahApproval();
      if (r.status.isOk && r.body is Map && r.body['success'] == true) {
        menunggu.value = intDari(r.body['menunggu']);
      }
    } catch (_) {}
  }
}

/// VERSI 76: approval quotation untuk SALES MANAGER & SALES SUPPORT — satu atau banyak sekaligus.
/// Available date: bawaan = available date masing-masing quotation (sama dengan modal Update Status web),
/// bisa diubah per quotation (ketuk tanggal di kartu) atau disamakan untuk semua di lembar keputusan.
class QuotationApprovalController extends GetxController {
  final controllerCari = TextEditingController();
  final scrollController = ScrollController();

  var list = <QuotationItem>[].obs;
  var dipilih = <int>{}.obs;

  /// tanggal hasil ubah per quotation: id -> [mulai, akhir]
  var tanggalUbah = <int, List<String>>{}.obs;
  var kataCari = ''.obs;
  var total = 0.obs;
  var isLoading = false.obs;
  var isLoadingMore = false.obs;
  var isProses = false.obs;
  int page = 1;
  int lastPage = 1;
  int _permintaan = 0;

  @override
  void onInit() {
    super.onInit();
    debounce(kataCari, (_) => muatUlang(), time: const Duration(milliseconds: 450));
    scrollController.addListener(() {
      if (scrollController.position.pixels >= scrollController.position.maxScrollExtent - 300) muatBerikutnya();
    });
    muatUlang();
  }

  @override
  void onClose() {
    scrollController.dispose();
    controllerCari.dispose();
    super.onClose();
  }

  bool get semuaDipilih => list.isNotEmpty && list.every((e) => dipilih.contains(e.id));

  List<QuotationItem> get itemDipilih => list.where((e) => dipilih.contains(e.id)).toList();

  double get totalDipilih => itemDipilih.fold(0.0, (a, e) => a + e.total);

  void toggle(int id) {
    if (dipilih.contains(id)) {
      dipilih.remove(id);
    } else {
      dipilih.add(id);
    }
  }

  void toggleSemua() {
    if (semuaDipilih) {
      dipilih.clear();
    } else {
      dipilih.addAll(list.map((e) => e.id));
    }
  }

  String mulai(QuotationItem q) => tanggalUbah[q.id]?[0] ?? q.mulai;

  String akhir(QuotationItem q) => tanggalUbah[q.id]?[1] ?? q.akhir;

  bool tanggalDiubah(QuotationItem q) => tanggalUbah.containsKey(q.id);

  Future<void> ubahTanggal(QuotationItem q) async {
    final h = await pilihAvailableDate(
        judul: 'Available date ${q.nomor}', mulai: mulai(q), akhir: akhir(q), asliMulai: q.mulai, asliAkhir: q.akhir);
    if (h == null) return;
    if (h[0] == q.mulai && h[1] == q.akhir) {
      tanggalUbah.remove(q.id);
    } else {
      tanggalUbah[q.id] = h;
    }
  }

  void muatUlang() => _ambil(1, tambah: false);

  void muatBerikutnya() {
    if (isLoading.isTrue || isLoadingMore.isTrue || page >= lastPage) return;
    _ambil(page + 1, tambah: true);
  }

  void _ambil(int halaman, {required bool tambah}) {
    final nomor = ++_permintaan;
    if (tambah) {
      isLoadingMore.value = true;
    } else {
      isLoading.value = true;
    }
    QuotationProvider.baru().getApproval({
      'page': '$halaman',
      'per_page': '30',
      'cari': controllerCari.text.trim(),
    }).then((r) {
      if (nomor != _permintaan) return;
      isLoading.value = false;
      isLoadingMore.value = false;
      final body = r.body;
      if (r.status.isOk && body is Map && body['success'] == true) {
        final data = (body['data'] is List ? body['data'] as List : [])
            .map((e) => QuotationItem.fromJson(Map<String, dynamic>.from(e)))
            .toList();
        page = intDari(body['page']);
        lastPage = intDari(body['last_page']);
        total.value = intDari(body['total']);
        QuotationBadge.menunggu.value = intDari(body['menunggu']);
        if (tambah) {
          list.addAll(data);
        } else {
          list.value = data;
          // pilihan yang sudah tidak ada di daftar (sudah diproses) dibuang
          final ada = data.map((e) => e.id).toSet();
          dipilih.removeWhere((id) => !ada.contains(id));
          tanggalUbah.removeWhere((id, _) => !ada.contains(id));
          if (scrollController.hasClients) scrollController.jumpTo(0);
        }
      } else if (!tambah) {
        if (r.status.connectionError) {
          dialogError('Tidak ada koneksi', 'Jaringan internet bermasalah, silahkan cek koneksi internet!');
        } else {
          dialogWarning('Ops...',
              body is Map ? '${body['message'] ?? body['status'] ?? 'Gagal memuat approval'}' : 'Gagal memuat approval');
        }
      }
    });
  }

  /// [status] APPROVE / NOT APPROVE untuk quotation yang dipilih (atau [hanya] satu quotation)
  Future<void> putuskan(String status, {QuotationItem? hanya}) async {
    final items = hanya != null ? [hanya] : itemDipilih;
    if (items.isEmpty) return;
    final ok = await bukaKeputusanQuotation(
      status: status,
      items: items,
      tanggal: {for (final q in items) q.id: [mulai(q), akhir(q)]},
    );
    if (ok) {
      for (final q in items) {
        dipilih.remove(q.id);
        tanggalUbah.remove(q.id);
      }
      muatUlang();
    }
  }
}
