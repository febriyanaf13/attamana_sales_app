import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../style/colors.dart';
import '../../sales_module/shared/sales_ui.dart';
import '../controllers/quotation_approval_controller.dart';
import '../controllers/quotation_controller.dart';
import '../controllers/quotation_form_controller.dart';
import '../models/quotation.dart';
import 'quotation_approval_view.dart';
import 'quotation_detail_view.dart';
import 'quotation_form_view.dart';

/// VERSI 76: menu Quotation di aplikasi Sales — daftar quotation + buat quotation baru (sama dengan Create Quotation di web).
/// Quotation baru langsung dikirim ke Sales Manager & Sales Support untuk approval (notifikasi HP).
class QuotationView extends GetView<QuotationController> {
  const QuotationView({Key? key}) : super(key: key);

  static Future<void> bukaForm() async {
    final hasil = await Get.to<bool>(
      () => const QuotationFormView(),
      binding: BindingsBuilder(() {
        Get.put<QuotationFormController>(QuotationFormController());
      }),
    );
    if (hasil == true && Get.isRegistered<QuotationController>()) {
      Get.find<QuotationController>().muatUlang();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSlate50,
      appBar: AppBar(
        title: Column(
          children: [
            const Text('Quotation', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Obx(() => Text('${fmtAngka(controller.total.value)} quotation',
                style: const TextStyle(fontSize: 11.5, color: Colors.white70))),
          ],
        ),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        actions: [
          Obx(() => controller.bolehApprove.isTrue
              ? IconButton(
                  tooltip: 'Approval quotation',
                  onPressed: () async {
                    await Get.to(() => const QuotationApprovalView(),
                        binding: BindingsBuilder(() => Get.put<QuotationApprovalController>(QuotationApprovalController())));
                    controller.muatUlang();
                  },
                  icon: Badge(
                    isLabelVisible: QuotationBadge.menunggu.value > 0,
                    label: Text('${QuotationBadge.menunggu.value}'),
                    backgroundColor: kOranye,
                    child: const Icon(Icons.fact_check_rounded),
                  ),
                )
              : const SizedBox()),
        ],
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
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        onPressed: () => bukaForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Quotation baru', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),
          Obx(() => SalesFilterChips(
                pilihan: QuotationController.filterStatus,
                aktif: controller.status.value,
                onPilih: controller.pilihStatus,
                jumlah: controller.jumlah.isEmpty ? null : Map<String, int>.from(controller.jumlah),
              )),
          const SizedBox(height: 6),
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
                    judul: 'Belum ada quotation',
                    pesan: 'Tekan "Quotation baru" untuk membuat penawaran harga ke customer.',
                    ikon: Icons.request_quote_outlined,
                  );
                }
                final n = controller.list.length;
                return ListView.separated(
                  controller: controller.scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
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
                    final q = controller.list[i];
                    return QuotationCard(
                      q: q,
                      tampilSales: controller.bolehApprove.isTrue,
                      onTap: () async {
                        final ubah = await Get.to<bool>(() => QuotationDetailView(quotationId: q.id, nomor: q.nomor));
                        if (ubah == true) controller.muatUlang();
                      },
                    );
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

/// kartu quotation (dipakai list Quotation)
class QuotationCard extends StatelessWidget {
  const QuotationCard({super.key, required this.q, this.onTap, this.tampilSales = false});

  final QuotationItem q;
  final VoidCallback? onTap;
  final bool tampilSales;

  @override
  Widget build(BuildContext context) {
    final w = warnaStatusQuotation(q.status);
    return SalesCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: w.withOpacity(0.10), borderRadius: BorderRadius.circular(14)),
                  child: Icon(Icons.request_quote_rounded, color: w, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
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
                      if (q.produkRingkas.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                            '${q.jumlahItem} produk • ${q.produkRingkas}${q.jumlahItem > 3 ? ', ...' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: kSlate500, fontWeight: FontWeight.w600)),
                      ],
                      if (tampilSales && q.sales.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(Icons.person_rounded, size: 13, color: kSlate500),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(q.sales,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, color: kSlate500, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: const BoxDecoration(
              color: Color(0xFFFBFCFE),
              border: Border(top: BorderSide(color: Color(0xFFEEF2F6))),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.event_available_rounded, size: 13, color: kSlate500),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(q.availableDate,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11.5, color: kSlate700, fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SalesBadge(teks: labelStatusQuotation(q.status), warna: w, ikon: ikonStatusQuotation(q.status)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Total', style: TextStyle(fontSize: 10.5, color: kSlate500)),
                    Text(fmtRupiah(q.total),
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: kSlate900)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
