// VERSI 49: item list Sample & Pricing (API GET sample).

import 'package:flutter/material.dart';

import '../../sales_module/shared/sales_ui.dart';

class SampleItem {
  final int sampleId;
  final String kodeSample;
  final String tanggal;
  final String dueDate;
  final String namaHotel;
  final String kota;
  final String tipeBarang;
  final String tipeCustomer;
  final String namaCustomer;
  final String status;
  final String statusApproval;
  final String statusKode;
  final String statusLabel;
  final int progres;
  final String foto;
  final bool bolehEdit;
  final bool bolehKirim; // VERSI 61
  final bool bolehUpdateStatus; // VERSI 61
  final List<LangkahRingkas> langkahRingkas; // VERSI 67: progres per langkah untuk kartu list

  SampleItem({
    required this.sampleId,
    required this.kodeSample,
    required this.tanggal,
    required this.dueDate,
    required this.namaHotel,
    required this.kota,
    required this.tipeBarang,
    required this.tipeCustomer,
    required this.namaCustomer,
    required this.status,
    required this.statusApproval,
    required this.statusKode,
    required this.statusLabel,
    required this.progres,
    required this.foto,
    required this.bolehEdit,
    this.bolehKirim = false,
    this.bolehUpdateStatus = false,
    this.langkahRingkas = const [],
  });

  factory SampleItem.fromJson(Map<String, dynamic> j) => SampleItem(
        sampleId: intDari(j['sample_id']),
        kodeSample: teksDari(j['kode_sample']),
        tanggal: teksDari(j['tanggal']),
        dueDate: teksDari(j['due_date']),
        namaHotel: teksDari(j['nama_hotel']),
        kota: teksDari(j['kota']),
        tipeBarang: teksDari(j['tipe_barang']),
        tipeCustomer: teksDari(j['tipe_customer']),
        namaCustomer: teksDari(j['nama_customer']),
        status: teksDari(j['status']),
        statusApproval: teksDari(j['status_approval']),
        statusKode: teksDari(j['status_kode']),
        statusLabel: teksDari(j['status_label']),
        progres: intDari(j['progres']),
        foto: teksDari(j['foto']),
        bolehEdit: boolDari(j['boleh_edit']),
        bolehKirim: boolDari(j['boleh_kirim']),
        bolehUpdateStatus: boolDari(j['boleh_update_status']),
        langkahRingkas: j['langkah_ringkas'] is List
            ? (j['langkah_ringkas'] as List).map((e) => LangkahRingkas.fromJson(Map<String, dynamic>.from(e as Map))).toList()
            : const [],
      );
}

/// VERSI 67: ringkasan satu langkah sample (API GET sample -> langkah_ringkas).
class LangkahRingkas {
  final String kode;
  final String nama;
  final String status; // BELUM MULAI / PROGRESS / DONE
  final int progres;

  const LangkahRingkas({required this.kode, required this.nama, required this.status, required this.progres});

  factory LangkahRingkas.fromJson(Map<String, dynamic> j) => LangkahRingkas(
        kode: teksDari(j['kode']),
        nama: teksDari(j['nama']),
        status: teksDari(j['status']),
        progres: intDari(j['progres']),
      );
}

/// VERSI 67: warna status langkah / sub-tahapan (sama dengan kartu langkah di detail sample: Done hijau, Progress biru, Belum abu-abu).
Color warnaStatusLangkah(String status) {
  switch (status) {
    case 'DONE':
      return kHijau;
    case 'PROGRESS':
      return kBiru;
  }
  return kSlate500;
}

/// VERSI 67: label status langkah / sub-tahapan
String labelStatusLangkah(String status) {
  switch (status) {
    case 'DONE':
      return 'Done';
    case 'PROGRESS':
      return 'Progress';
  }
  return 'Belum mulai';
}

/// VERSI 67: 17.5 -> "17,5" ; 100.0 -> "100"
String fmtPersen(dynamic v) {
  final n = angkaDari(v);
  final t = n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(1);
  return t.replaceAll('.', ',');
}

Color warnaStatusSample(String kode) {
  switch (kode) {
    case 'MENUNGGU_APPROVAL':
      return kOranye;
    case 'DITOLAK':
    case 'FAIL':
      return kMerah;
    case 'PROSES':
    case 'RND':
      return kBiru;
    case 'READY_TO_DELIVERED':
      return const Color(0xFF0D9488);
    case 'DELIVERED_SAMPLE_TO_CUSTOMER':
      return const Color(0xFF4F46E5);
    case 'APPROVED':
      return kHijau;
    case 'REVISI':
      return kUngu;
  }
  return kSlate500;
}

IconData ikonStatusSample(String kode) {
  switch (kode) {
    case 'MENUNGGU_APPROVAL':
      return Icons.hourglass_top_rounded;
    case 'DITOLAK':
      return Icons.block_rounded;
    case 'FAIL':
      return Icons.cancel_rounded;
    case 'PROSES':
    case 'RND':
      return Icons.science_rounded;
    case 'READY_TO_DELIVERED':
      return Icons.inventory_2_rounded;
    case 'DELIVERED_SAMPLE_TO_CUSTOMER':
      return Icons.local_shipping_rounded;
    case 'APPROVED':
      return Icons.verified_rounded;
    case 'REVISI':
      return Icons.edit_note_rounded;
  }
  return Icons.fiber_new_rounded;
}
