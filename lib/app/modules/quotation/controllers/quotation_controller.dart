import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../components/custom_dialog.dart';
import '../../sales_module/shared/sales_ui.dart';
import '../models/quotation.dart';
import '../providers/quotation_provider.dart';
import 'quotation_approval_controller.dart';

/// VERSI 76: daftar quotation (SALES: miliknya; role lain: semua, sama dengan list web).
class QuotationController extends GetxController {
  final controllerCari = TextEditingController();
  final scrollController = ScrollController();

  static const filterStatus = {
    'SEMUA': 'Semua',
    'PERLU_APPROVAL': 'Menunggu',
    'APPROVE': 'Approved',
    'NOT_APPROVE': 'Not approved',
    'VOID': 'Void',
  };

  var list = <QuotationItem>[].obs;
  var status = 'SEMUA'.obs;
  var kataCari = ''.obs;
  var total = 0.obs;
  var jumlah = <String, int>{}.obs;
  var bolehApprove = false.obs;
  var isLoading = false.obs;
  var isLoadingMore = false.obs;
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

  void pilihStatus(String kode) {
    if (status.value == kode) return;
    status.value = kode;
    muatUlang();
  }

  void muatUlang() {
    _ambil(1, tambah: false);
    if (bolehApprove.isTrue) QuotationBadge.muat();
  }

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
    QuotationProvider.baru().getList({
      'page': '$halaman',
      'per_page': '15',
      'cari': controllerCari.text.trim(),
      'status': status.value == 'SEMUA' ? '' : status.value,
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
        bolehApprove.value = boolDari(body['boleh_approve']);
        if (body['jumlah'] is Map) {
          jumlah.value = Map<String, dynamic>.from(body['jumlah']).map((k, v) => MapEntry(k, intDari(v)));
        }
        if (tambah) {
          list.addAll(data);
        } else {
          list.value = data;
          if (scrollController.hasClients) scrollController.jumpTo(0);
        }
      } else if (!tambah) {
        if (r.status.connectionError) {
          dialogError('Tidak ada koneksi', 'Jaringan internet bermasalah, silahkan cek koneksi internet!');
        } else {
          dialogWarning('Ops...',
              body is Map ? '${body['message'] ?? body['status'] ?? 'Gagal memuat quotation'}' : 'Gagal memuat quotation');
        }
      }
    });
  }
}
