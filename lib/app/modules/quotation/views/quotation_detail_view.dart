import 'package:flutter/material.dart';

import '../../../style/colors.dart';
import '../../sales_module/shared/sales_ui.dart';
import '../models/quotation.dart';
import '../providers/quotation_provider.dart';
import 'quotation_keputusan_sheet.dart';

/// VERSI 76: detail quotation (isi sama dengan halaman Detail quotation di web).
/// Untuk Sales Manager / Sales Support, quotation yang menunggu bisa langsung di-approve / not approve dari sini.
/// Halaman ditutup dengan hasil `true` bila status berubah.
class QuotationDetailView extends StatefulWidget {
  const QuotationDetailView({super.key, required this.quotationId, this.nomor = ''});

  final int quotationId;
  final String nomor;

  @override
  State<QuotationDetailView> createState() => _QuotationDetailViewState();
}

class _QuotationDetailViewState extends State<QuotationDetailView> {
  QuotationDetail? d;
  bool loading = true;
  String error = '';
  bool berubah = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      loading = true;
      error = '';
    });
    final r = await QuotationProvider.baru().getDetail(widget.quotationId);
    if (!mounted) return;
    final body = r.body;
    setState(() {
      loading = false;
      if (r.status.isOk && body is Map && body['success'] == true && body['data'] is Map) {
        d = QuotationDetail.fromJson(Map<String, dynamic>.from(body['data']));
      } else if (r.status.connectionError) {
        error = 'Jaringan internet bermasalah, silahkan cek koneksi internet!';
      } else {
        error = body is Map ? '${body['message'] ?? body['status'] ?? 'Gagal memuat quotation'}' : 'Gagal memuat quotation';
      }
    });
  }

  Future<void> _putuskan(String status) async {
    final q = d!.info;
    final ok = await bukaKeputusanQuotation(status: status, items: [q], tanggal: {q.id: [q.mulai, q.akhir]});
    if (ok) {
      berubah = true;
      _muat();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(berubah);
      },
      child: Scaffold(
        backgroundColor: kSlate50,
        appBar: AppBar(
          title: Text(d?.info.nomor ?? (widget.nomor.isEmpty ? 'Detail Quotation' : widget.nomor),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          backgroundColor: kPrimaryColor,
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 0,
          leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => Navigator.of(context).pop(berubah)),
        ),
        bottomNavigationBar: d != null && d!.bolehApprove ? _barApproval() : null,
        body: loading && d == null
            ? const Center(child: CircularProgressIndicator(color: kPrimaryColor))
            : d == null
                ? SalesKosong(judul: 'Quotation tidak dapat dimuat', pesan: error, ikon: Icons.cloud_off_rounded)
                : RefreshIndicator(color: kPrimaryColor, onRefresh: _muat, child: _isi(d!)),
      ),
    );
  }

  Widget _barApproval() {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: BoxDecoration(color: Colors.white, boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, -3)),
        ]),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _putuskan('NOT APPROVE'),
                icon: const Icon(Icons.close_rounded),
                label: const Text('Not approve', style: TextStyle(fontWeight: FontWeight.w800)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: kMerah,
                  side: const BorderSide(color: kMerah),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _putuskan('APPROVE'),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Approve', style: TextStyle(fontWeight: FontWeight.w800)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kHijau,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _isi(QuotationDetail d) {
    final q = d.info;
    final w = warnaStatusQuotation(q.status);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        // ringkasan
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [kPrimaryColor, Color.lerp(kPrimaryColor, Colors.black, 0.25)!],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [BoxShadow(color: kPrimaryColor.withOpacity(0.25), blurRadius: 16, offset: const Offset(0, 8))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(q.customer.isEmpty ? '-' : q.customer,
                        style: const TextStyle(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.w900)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(ikonStatusQuotation(q.status), size: 13, color: w),
                        const SizedBox(width: 4),
                        Text(labelStatusQuotation(q.status),
                            style: TextStyle(color: w, fontSize: 11, fontWeight: FontWeight.w900)),
                      ],
                    ),
                  ),
                ],
              ),
              if (q.kota.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(q.kota, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ),
              const SizedBox(height: 16),
              const Text('Total', style: TextStyle(color: Colors.white70, fontSize: 11.5)),
              Text(fmtRupiah(q.total),
                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
              Text(q.inclusiveTax ? 'Harga termasuk pajak' : 'Harga belum termasuk pajak',
                  style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.14), borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    const Icon(Icons.event_available_rounded, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    const Text('Available', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(q.availableDate,
                          textAlign: TextAlign.right,
                          style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (q.status != 'PERLU APPROVAL') ...[
          const SalesSectionTitle('Approval', ikon: Icons.fact_check_rounded),
          SalesCard(
            child: Column(
              children: [
                SalesInfoRow('Status', labelStatusQuotation(q.status), tebal: true),
                if (d.approver.isNotEmpty) SalesInfoRow('Oleh', d.approver),
                if (q.tglApproval.isNotEmpty) SalesInfoRow('Tanggal', fmtTanggal(q.tglApproval)),
                SalesInfoRow('Notes', q.catatan),
              ],
            ),
          ),
        ],
        const SalesSectionTitle('Informasi', ikon: Icons.info_outline_rounded),
        SalesCard(
          child: Column(
            children: [
              SalesInfoRow('Tanggal', fmtTanggal(q.tanggal)),
              SalesInfoRow('Sales', q.sales),
              SalesInfoRow('Payment terms', d.paymentTerms),
              SalesInfoRow('Price FCA', d.refFob),
              SalesInfoRow('Delivery lead time', d.deliveryLead),
              SalesInfoRow('Bank', d.bank),
              SalesInfoRow('Dibuat oleh', d.dibuatOleh),
            ],
          ),
        ),
        const SalesSectionTitle('Alamat', ikon: Icons.location_on_outlined),
        SalesCard(
          child: Column(
            children: [
              SalesInfoRow('Invoice address', d.invoiceAddress),
              SalesInfoRow('Delivery address', d.deliveryAddress),
            ],
          ),
        ),
        SalesSectionTitle('Produk (${d.item.length})', ikon: Icons.inventory_2_outlined),
        ...d.item.map((it) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SalesCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(it.kode, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: kSlate500)),
                    Text(it.nama, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kSlate900)),
                    if (it.description.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(it.description, style: const TextStyle(fontSize: 12, color: kSlate500)),
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _Angka('Qty', '${fmtAngka(it.qty)} ${it.satuan}'.trim()),
                        _Angka('Harga', fmtRupiah(it.price)),
                        _Angka('Tax', '${fmtAngka(it.tax)}%'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _Angka('Min. order', '${fmtAngka(it.minimumOrder)} ${it.satuan}'.trim()),
                        const Spacer(),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('Subtotal', style: TextStyle(fontSize: 10.5, color: kSlate500)),
                            Text(fmtRupiah(it.subTotal),
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: kSlate900)),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }
}

class _Angka extends StatelessWidget {
  const _Angka(this.label, this.nilai);

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10.5, color: kSlate500)),
          Text(nilai, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: kSlate700)),
        ],
      ),
    );
  }
}
