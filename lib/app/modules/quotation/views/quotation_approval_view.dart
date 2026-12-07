import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../style/colors.dart';
import '../../sales_module/shared/sales_ui.dart';
import '../controllers/quotation_approval_controller.dart';
import '../models/quotation.dart';
import 'quotation_detail_view.dart';

/// VERSI 76: Approval Quotation (Sales Manager & Sales Support).
/// Centang satu / beberapa / semua quotation lalu Approve atau Not approve sekaligus.
/// Available date bisa diubah per quotation (ketuk baris tanggal di kartu) sebelum di-approve.
class QuotationApprovalView extends GetView<QuotationApprovalController> {
  const QuotationApprovalView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSlate50,
      appBar: AppBar(
        title: Column(
          children: [
            const Text('Approval Quotation', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Obx(() => Text('${fmtAngka(controller.total.value)} menunggu approval',
                style: const TextStyle(fontSize: 11.5, color: Colors.white70))),
          ],
        ),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(66),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: SalesSearchBox(
              controller: controller.controllerCari,
              hint: 'Cari nomor, customer, sales...',
              onChanged: (v) => controller.kataCari.value = v,
            ),
          ),
        ),
      ),
      bottomNavigationBar: Obx(() => AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: controller.dipilih.isEmpty
                ? const SizedBox.shrink()
                : _BarAksi(c: controller, n: controller.dipilih.length, total: controller.totalDipilih),
          )),
      body: Column(
        children: [
          Obx(() => controller.list.isEmpty
              ? const SizedBox(height: 8)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                  child: Row(
                    children: [
                      Checkbox(
                        value: controller.semuaDipilih,
                        activeColor: kPrimaryColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                        onChanged: (_) => controller.toggleSemua(),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: controller.toggleSemua,
                          child: Text(controller.semuaDipilih ? 'Batal pilih semua' : 'Pilih semua',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: kSlate700)),
                        ),
                      ),
                      if (controller.dipilih.isNotEmpty)
                        Text('${controller.dipilih.length} dipilih',
                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: kPrimaryColor)),
                    ],
                  ),
                )),
          Expanded(
            child: RefreshIndicator(
              color: kPrimaryColor,
              onRefresh: () async => controller.muatUlang(),
              child: Obx(() {
                if (controller.isLoading.isTrue && controller.list.isEmpty) {
                  return const Center(child: CircularProgressIndicator(color: kPrimaryColor));
                }
                if (controller.list.isEmpty) {
                  return const SalesKosong(
                    judul: 'Semua beres!',
                    pesan: 'Tidak ada quotation yang menunggu approval.',
                    ikon: Icons.task_alt_rounded,
                  );
                }
                final n = controller.list.length;
                return ListView.separated(
                  controller: controller.scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: n + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    if (i == n) {
                      return Obx(() => controller.isLoadingMore.isTrue
                          ? const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(child: CircularProgressIndicator(strokeWidth: 2.5, color: kPrimaryColor)),
                            )
                          : const SizedBox(height: 8));
                    }
                    // nilai reaktif dibaca di dalam Obx supaya kartu ikut berubah saat dipilih / tanggal diubah
                    return Obx(() {
                      final q = controller.list[i];
                      return _KartuApproval(
                        c: controller,
                        q: q,
                        pilih: controller.dipilih.contains(q.id),
                        diubah: controller.tanggalDiubah(q),
                        mulai: controller.mulai(q),
                        akhir: controller.akhir(q),
                      );
                    });
                  },
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuApproval extends StatelessWidget {
  const _KartuApproval(
      {required this.c,
      required this.q,
      required this.pilih,
      required this.diubah,
      required this.mulai,
      required this.akhir});

  final QuotationApprovalController c;
  final QuotationItem q;
  final bool pilih;
  final bool diubah;
  final String mulai;
  final String akhir;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: pilih ? kPrimaryColor : const Color(0xFFEEF2F6), width: pilih ? 1.6 : 1),
        boxShadow: [BoxShadow(color: kSlate900.withOpacity(pilih ? 0.08 : 0.04), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => c.toggle(q.id),
          onLongPress: () => _bukaDetail(),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 10, 14, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: pilih,
                      activeColor: kPrimaryColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                      onChanged: (_) => c.toggle(q.id),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(q.nomor,
                                      style: const TextStyle(
                                          fontSize: 12, fontWeight: FontWeight.w800, color: kSlate500, letterSpacing: 0.3)),
                                ),
                                Text(fmtTanggal(q.tanggal), style: const TextStyle(fontSize: 11, color: kSlate500)),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(q.customer.isEmpty ? '-' : q.customer,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: kSlate900)),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 11,
                                  backgroundColor: kPrimaryColor.withOpacity(0.12),
                                  child: Text(inisial(q.sales),
                                      style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: kPrimaryColor)),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(q.sales.isEmpty ? '-' : q.sales,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12, color: kSlate700, fontWeight: FontWeight.w600)),
                                ),
                              ],
                            ),
                            if (q.produkRingkas.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text('${q.jumlahItem} produk • ${q.produkRingkas}${q.jumlahItem > 3 ? ', ...' : ''}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, color: kSlate500)),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                decoration: const BoxDecoration(
                  color: Color(0xFFFBFCFE),
                  border: Border(top: BorderSide(color: Color(0xFFEEF2F6))),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => c.ubahTanggal(q),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: diubah ? kBiru.withOpacity(0.08) : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: diubah ? kBiru.withOpacity(0.5) : const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.event_available_rounded, size: 15, color: diubah ? kBiru : kSlate500),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(diubah ? 'Available date (diubah)' : 'Available date',
                                        style: TextStyle(fontSize: 9.5, color: diubah ? kBiru : kSlate500, fontWeight: FontWeight.w700)),
                                    Text('${fmtTanggal(mulai)} - ${fmtTanggal(akhir)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 11.5, color: kSlate900, fontWeight: FontWeight.w800)),
                                  ],
                                ),
                              ),
                              const Icon(Icons.edit_calendar_rounded, size: 15, color: kSlate500),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(q.inclusiveTax ? 'Total (incl. tax)' : 'Total', style: const TextStyle(fontSize: 10, color: kSlate500)),
                        Text(fmtRupiahRingkas(q.total),
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: kSlate900)),
                      ],
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: _bukaDetail,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Lihat detail', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: kPrimaryColor)),
                      SizedBox(width: 4),
                      Icon(Icons.chevron_right_rounded, size: 18, color: kPrimaryColor),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _bukaDetail() async {
    final ubah = await Get.to<bool>(() => QuotationDetailView(quotationId: q.id, nomor: q.nomor));
    if (ubah == true) c.muatUlang();
  }
}

class _BarAksi extends StatelessWidget {
  const _BarAksi({required this.c, required this.n, required this.total});

  final QuotationApprovalController c;
  final int n;
  final double total;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 14, offset: const Offset(0, -4))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('$n quotation dipilih',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: kSlate700)),
                ),
                Text(fmtRupiah(total),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: kSlate900)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => c.putuskan('NOT APPROVE'),
                    icon: const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Not approve',
                        maxLines: 1, softWrap: false, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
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
                    onPressed: () => c.putuskan('APPROVE'),
                    icon: const Icon(Icons.check_rounded, size: 20),
                    label: Text('Approve ($n)', style: const TextStyle(fontWeight: FontWeight.w900)),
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
          ],
        ),
      ),
    );
  }
}
