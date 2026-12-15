import 'package:flutter/material.dart';

import '../../../style/colors.dart';
import '../../sales_module/sales_order/views/so_tracking_detail_view.dart';
import '../../sales_module/shared/sales_ui.dart';
import '../providers/notifikasi_provider.dart';

/// VERSI 84: detail notifikasi SOP Customer Service (hanya baca), dibuka dari menu Notifikasi.
/// halaman: KOMPLAIN | DISCREPANCY | PELANGGAN | REVIEW_AKUN | PENGUMUMAN (API notifikasi/detail).
class NotifikasiDetailView extends StatefulWidget {
  const NotifikasiDetailView({super.key, required this.halaman, required this.id});

  final String halaman;
  final int id;

  static const judulHalaman = {
    'KOMPLAIN': 'Detail Komplain',
    'DISCREPANCY': 'Discrepancy Barang',
    'PELANGGAN': 'Info Pelanggan',
    'REVIEW_AKUN': 'Review Akun',
    'PENGUMUMAN': 'Pengumuman',
  };

  static IconData ikon(String halaman) {
    switch (halaman) {
      case 'KOMPLAIN':
        return Icons.support_agent_rounded;
      case 'DISCREPANCY':
        return Icons.inventory_2_rounded;
      case 'PELANGGAN':
        return Icons.storefront_rounded;
      case 'REVIEW_AKUN':
        return Icons.fact_check_rounded;
      case 'PENGUMUMAN':
        return Icons.campaign_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  @override
  State<NotifikasiDetailView> createState() => _NotifikasiDetailViewState();
}

class _NotifikasiDetailViewState extends State<NotifikasiDetailView> {
  Map<String, dynamic>? d;
  bool loading = true;
  String pesan = '';

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => loading = true);
    final r = await NotifikasiProvider().getDetail(widget.halaman, widget.id);
    if (!mounted) return;
    final body = r.body;
    setState(() {
      loading = false;
      if (r.status.isOk && body is Map && body['success'] == true) {
        d = Map<String, dynamic>.from(body);
        pesan = '';
      } else {
        d = null;
        pesan = body is Map ? '${body['message'] ?? 'Gagal memuat data'}' : 'Gagal memuat data, periksa koneksi internet.';
      }
    });
  }

  List<Map<String, dynamic>> _list(dynamic v) =>
      v is List ? v.map((e) => Map<String, dynamic>.from(e as Map)).toList() : <Map<String, dynamic>>[];

  Color _warnaStatus(String s) {
    final t = s.toUpperCase();
    if (t.contains('CLOSED') || t.contains('SELESAI') || t.contains('AKTIF')) return kHijau;
    if (t.contains('OPEN') || t.contains('DORMANT') || t.contains('TERLAMBAT')) return kMerah;
    if (t.contains('INVESTIGASI') || t.contains('PROSES') || t.contains('SOLUSI') || t.contains('JADWAL')) return kOranye;
    return kBiru;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSlate50,
      appBar: AppBar(
        title: Text(NotifikasiDetailView.judulHalaman[widget.halaman] ?? 'Detail',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        backgroundColor: kPrimaryColor,
        centerTitle: true,
        elevation: 0,
      ),
      body: RefreshIndicator(
        color: kPrimaryColor,
        onRefresh: _muat,
        child: loading && d == null
            ? const Center(child: CircularProgressIndicator(color: kPrimaryColor))
            : d == null
                ? SalesKosong(judul: 'Data tidak dapat dimuat', pesan: pesan, ikon: Icons.cloud_off_rounded)
                : _isi(d!),
      ),
    );
  }

  Widget _isi(Map<String, dynamic> d) {
    final status = teksDari(d['status']);
    final baris = _list(d['baris']);
    final riwayat = _list(d['riwayat']);
    final soId = intDari(d['so_id']);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        SalesCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: kPrimaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(NotifikasiDetailView.ikon(widget.halaman), color: kPrimaryColor, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(teksDari(d['judul']),
                        style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: kSlate900)),
                  ),
                ],
              ),
              if (status.isNotEmpty) ...[
                const SizedBox(height: 10),
                SalesBadge(teks: status, warna: _warnaStatus(status)),
              ],
              const SizedBox(height: 8),
              for (final b in baris)
                if (teksDari(b['nilai']).length > 60)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(teksDari(b['label']), style: const TextStyle(fontSize: 12.5, color: kSlate500)),
                        const SizedBox(height: 3),
                        Text(teksDari(b['nilai']),
                            style: const TextStyle(fontSize: 13, color: kSlate900, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  )
                else
                  SalesInfoRow(teksDari(b['label']), teksDari(b['nilai'])),
            ],
          ),
        ),
        if (soId > 0) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 46,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: kPrimaryColor,
                side: const BorderSide(color: kPrimaryColor),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => SoTrackingDetailView(pesananId: soId))),
              icon: const Icon(Icons.receipt_long_rounded),
              label: const Text('Lihat tracking SO', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
        if (riwayat.isNotEmpty) ...[
          SalesSectionTitle(widget.halaman == 'PELANGGAN' ? 'Indikator tren' : 'Riwayat',
              ikon: Icons.history_rounded),
          SalesCard(
            child: Column(
              children: [
                for (var i = 0; i < riwayat.length; i++) ...[
                  if (i > 0) const Divider(height: 18),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Icon(Icons.circle, size: 8, color: kSlate500),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(teksDari(riwayat[i]['teks']),
                                style: const TextStyle(fontSize: 12.5, color: kSlate900, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text(teksDari(riwayat[i]['waktu']),
                                style: const TextStyle(fontSize: 11, color: kSlate500)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
