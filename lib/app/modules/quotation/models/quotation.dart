import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../sales_module/shared/sales_ui.dart';

/// VERSI 76: data quotation dari API (quotation, quotation/{id}, quotation/approval).
class QuotationItem {
  final int id;
  final String nomor;
  final String tanggal;
  final String mulai; // available date awal (valid_date_start)
  final String akhir; // available date akhir (valid_date_end)
  final String customer;
  final String corporate;
  final String kota;
  final String sales;
  final double total;
  final bool inclusiveTax;
  final String status; // PERLU APPROVAL | APPROVE | NOT APPROVE | VOID
  final String catatan;
  final String tglApproval;
  final int jumlahItem;
  final String produkRingkas;
  final String dibuat;

  QuotationItem({
    required this.id,
    required this.nomor,
    required this.tanggal,
    required this.mulai,
    required this.akhir,
    required this.customer,
    required this.corporate,
    required this.kota,
    required this.sales,
    required this.total,
    required this.inclusiveTax,
    required this.status,
    required this.catatan,
    required this.tglApproval,
    required this.jumlahItem,
    required this.produkRingkas,
    required this.dibuat,
  });

  factory QuotationItem.fromJson(Map<String, dynamic> j) => QuotationItem(
        id: intDari(j['quotation_id']),
        nomor: teksDari(j['quotation_number']),
        tanggal: teksDari(j['quotation_date']),
        mulai: teksDari(j['valid_date_start']),
        akhir: teksDari(j['valid_date_end']),
        customer: teksDari(j['customer']),
        corporate: teksDari(j['corporate']),
        kota: teksDari(j['kota']),
        sales: teksDari(j['sales']),
        total: angkaDari(j['total']),
        inclusiveTax: boolDari(j['inclusive_tax']),
        status: teksDari(j['status']),
        catatan: teksDari(j['catatan']),
        tglApproval: teksDari(j['tgl_approval']),
        jumlahItem: intDari(j['jumlah_item']),
        produkRingkas: teksDari(j['produk_ringkas']),
        dibuat: teksDari(j['dibuat']),
      );

  bool get menunggu => status == 'PERLU APPROVAL';

  /// "06 Des 2026 - 31 Des 2026"
  String get availableDate => '${fmtTanggal(mulai)} - ${fmtTanggal(akhir)}';
}

class QuotationBaris {
  final int productId;
  final String kode;
  final String nama;
  final String satuan;
  final String description;
  final double qty;
  final double price;
  final double tax;
  final double minimumOrder;
  final double subTotal;

  QuotationBaris({
    required this.productId,
    required this.kode,
    required this.nama,
    required this.satuan,
    required this.description,
    required this.qty,
    required this.price,
    required this.tax,
    required this.minimumOrder,
    required this.subTotal,
  });

  factory QuotationBaris.fromJson(Map<String, dynamic> j) => QuotationBaris(
        productId: intDari(j['product_id']),
        kode: teksDari(j['kode']),
        nama: teksDari(j['nama']),
        satuan: teksDari(j['satuan']),
        description: teksDari(j['description']),
        qty: angkaDari(j['qty']),
        price: angkaDari(j['price']),
        tax: angkaDari(j['tax']),
        minimumOrder: angkaDari(j['minimum_order']),
        subTotal: angkaDari(j['sub_total']),
      );
}

class QuotationDetail {
  final QuotationItem info;
  final String invoiceAddress;
  final String deliveryAddress;
  final String paymentTerms;
  final String refFob;
  final String deliveryLead;
  final String bank;
  final String dibuatOleh;
  final String approver;
  final List<QuotationBaris> item;
  final bool bolehApprove;

  QuotationDetail({
    required this.info,
    required this.invoiceAddress,
    required this.deliveryAddress,
    required this.paymentTerms,
    required this.refFob,
    required this.deliveryLead,
    required this.bank,
    required this.dibuatOleh,
    required this.approver,
    required this.item,
    required this.bolehApprove,
  });

  factory QuotationDetail.fromJson(Map<String, dynamic> j) => QuotationDetail(
        info: QuotationItem.fromJson(j),
        invoiceAddress: teksDari(j['invoice_address']),
        deliveryAddress: teksDari(j['delivery_address']),
        paymentTerms: teksDari(j['payment_terms_label']),
        refFob: teksDari(j['ref_fob']),
        deliveryLead: teksDari(j['delivery_lead_time']),
        bank: teksDari(j['bank']),
        dibuatOleh: teksDari(j['dibuat_oleh']),
        approver: teksDari(j['approver']),
        item: (j['item'] is List ? j['item'] as List : [])
            .map((e) => QuotationBaris.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        bolehApprove: boolDari(j['boleh_approve']),
      );
}

Color warnaStatusQuotation(String status) {
  switch (status) {
    case 'APPROVE':
      return kHijau;
    case 'NOT APPROVE':
      return kMerah;
    case 'VOID':
      return kSlate500;
    default:
      return kOranye;
  }
}

IconData ikonStatusQuotation(String status) {
  switch (status) {
    case 'APPROVE':
      return Icons.verified_rounded;
    case 'NOT APPROVE':
      return Icons.cancel_rounded;
    case 'VOID':
      return Icons.block_rounded;
    default:
      return Icons.hourglass_top_rounded;
  }
}

String labelStatusQuotation(String status) {
  switch (status) {
    case 'APPROVE':
      return 'Approved';
    case 'NOT APPROVE':
      return 'Not approved';
    case 'VOID':
      return 'Void';
    default:
      return 'Menunggu approval';
  }
}

/// "Rp 5,5 jt" untuk kartu ringkas; angka penuh tetap tampil di detail
String fmtRupiahRingkas(double v) {
  if (v.abs() >= 1000000000) return 'Rp ${fmtAngka((v / 1000000000 * 10).round() / 10)} M';
  if (v.abs() >= 1000000) return 'Rp ${fmtAngka((v / 1000000 * 10).round() / 10)} jt';
  return fmtRupiah(v);
}

/// VERSI 76 (revisi): pesan gagal API yang selalu berisi. Laravel menjawab route yang tidak ada dengan
/// HTTP 404 + {"message": ""}, sehingga dulu muncul popup "Ops..." tanpa pesan.
String pesanGagalApi(Response r, String bawaan) {
  if (r.status.connectionError) return 'Jaringan internet bermasalah, silahkan cek koneksi internet!';
  final b = r.body;
  if (b is Map) {
    final m = '${b['message'] ?? b['status'] ?? ''}'.trim();
    if (m.isNotEmpty) return m;
  }
  final kode = r.statusCode;
  if (kode == 404 || kode == 405) {
    return 'Fitur quotation belum aktif di server (HTTP $kode). Hubungi admin untuk memasang update web quotation (versi 76).';
  }
  if (kode != null && kode >= 500) return '$bawaan. Terjadi kesalahan di server (HTTP $kode).';
  return kode == null ? bawaan : '$bawaan (HTTP $kode).';
}
