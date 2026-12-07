import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../components/custom_dialog.dart';
import '../../../style/colors.dart';
import '../../sales_module/shared/sales_ui.dart';
import '../controllers/quotation_form_controller.dart';
import 'quotation_keputusan_sheet.dart';

/// VERSI 76: form Quotation baru (isian sama dengan Create Quotation di web).
/// Setelah disimpan, quotation berstatus menunggu approval dan Sales Manager / Sales Support mendapat notifikasi.
class QuotationFormView extends GetView<QuotationFormController> {
  const QuotationFormView({Key? key}) : super(key: key);

  Future<void> _simpan(BuildContext context) async {
    final ok = await controller.simpan();
    if (ok && context.mounted) {
      // ditutup dengan Navigator: Get.back() hanya menutup snackbar bila masih tampil (lihat v75)
      Navigator.of(context).pop(true);
      dialogSuccess('Berhasil', 'Quotation tersimpan dan dikirim untuk approval Sales Manager / Sales Support.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSlate50,
      appBar: AppBar(
        title: const Text('Quotation Baru', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      bottomNavigationBar: Obx(() => controller.isLoading.isTrue || controller.gagalMuat.isNotEmpty
          ? const SizedBox.shrink()
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                decoration: BoxDecoration(color: Colors.white, boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 12, offset: const Offset(0, -3)),
                ]),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total ${controller.produk.length} produk',
                              style: const TextStyle(fontSize: 11.5, color: kSlate500)),
                          Text(fmtRupiah(controller.total),
                              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: kSlate900)),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: controller.isSaving.isTrue ? null : () => _simpan(context),
                      icon: controller.isSaving.isTrue
                          ? const SizedBox(
                              width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                          : const Icon(Icons.send_rounded, size: 18),
                      label: Text(controller.isSaving.isTrue ? 'Menyimpan...' : 'Simpan & ajukan',
                          style: const TextStyle(fontWeight: FontWeight.w900)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kPrimaryColor,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: kPrimaryColor.withOpacity(0.5),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ],
                ),
              ),
            )),
      body: Obx(() {
        if (controller.isLoading.isTrue) {
          return const Center(child: CircularProgressIndicator(color: kPrimaryColor));
        }
        if (controller.gagalMuat.isNotEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_rounded, size: 56, color: kSlate500),
                  const SizedBox(height: 10),
                  Text(controller.gagalMuat.value, textAlign: TextAlign.center, style: const TextStyle(color: kSlate700)),
                  const SizedBox(height: 14),
                  OutlinedButton(onPressed: controller.muatMaster, child: const Text('Coba lagi')),
                ],
              ),
            ),
          );
        }
        return Form(
          key: controller.formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              const SalesSectionTitle('Customer', ikon: Icons.apartment_rounded),
              SalesCard(
                child: Column(
                  children: [
                    if (controller.bisaPilihSales) ...[
                      SalesPickerField(
                          label: 'Sales', nilai: controller.salesNama.value, wajib: true, onTap: controller.pilihSales),
                      const SizedBox(height: 14),
                    ] else ...[
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: kPrimaryColor.withOpacity(0.12),
                            child: Text(inisial(controller.salesNama.value),
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: kPrimaryColor)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Sales', style: TextStyle(fontSize: 11, color: kSlate500)),
                                Text(controller.salesNama.value.isEmpty ? '-' : controller.salesNama.value,
                                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: kSlate900)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],
                    SalesPickerField(
                      label: 'Customer',
                      nilai: controller.customerNama.value.isEmpty
                          ? ''
                          : controller.customerNama.value +
                              (controller.customerKota.value.isEmpty ? '' : ' • ${controller.customerKota.value}'),
                      hint: 'Cari & pilih customer',
                      wajib: true,
                      onTap: controller.pilihCustomer,
                    ),
                    const SizedBox(height: 14),
                    SalesTextField(label: 'Invoice address', controller: controller.cInvoice, maxLines: 3, maxLength: 240),
                    const SizedBox(height: 14),
                    SalesTextField(label: 'Delivery address', controller: controller.cDelivery, maxLines: 3, maxLength: 240),
                  ],
                ),
              ),
              const SalesSectionTitle('Tanggal & ketentuan', ikon: Icons.rule_rounded),
              SalesCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SalesDateField(
                        label: 'Tanggal quotation',
                        controller: controller.cTanggal,
                        wajib: true,
                        onChanged: controller.tanggalBerubah),
                    const SizedBox(height: 16),
                    const SalesFieldLabel('Available date', wajib: true),
                    const Padding(
                      padding: EdgeInsets.only(left: 2, bottom: 8),
                      child: Text('Masa berlaku harga. Approver dapat menyesuaikannya saat approval.',
                          style: TextStyle(fontSize: 11.5, color: kSlate500)),
                    ),
                    RentangTanggalField(
                      key: ValueKey('tgl${controller.versiTanggal.value}'),
                      cMulai: controller.cMulai,
                      cAkhir: controller.cAkhir,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: SalesPickerField(
                              label: 'Payment terms', nilai: controller.labelTerm, wajib: true, onTap: controller.pilihTerm),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SalesFieldLabel('Tax inclusive'),
                            Container(
                              height: 48,
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              decoration: BoxDecoration(
                                color: kSlate50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: Row(
                                children: [
                                  Text(controller.inclusiveTax.isTrue ? 'Ya' : 'Tidak',
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kSlate700)),
                                  Switch(
                                    value: controller.inclusiveTax.value,
                                    activeColor: kPrimaryColor,
                                    onChanged: (v) => controller.inclusiveTax.value = v,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SalesTextField(
                        label: 'Price FCA',
                        hint: 'Price FCA based on (contoh: Semarang)',
                        controller: controller.cFob,
                        wajib: true,
                        maxLength: 100),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: SalesPickerField(
                              label: 'Delivery lead time', nilai: controller.labelLead, wajib: true, onTap: controller.pilihLead),
                        ),
                        if (controller.lead.value == 'CUSTOM') ...[
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: SalesTextField(
                                label: 'Hari kerja', controller: controller.cLeadCustom, wajib: true, angka: true, maxLength: 4),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SalesSectionTitle('Bank pembayaran', ikon: Icons.account_balance_rounded),
              ...controller.listBank.map((b) {
                final id = intDari(b['bank_id']);
                final aktif = controller.bankId.value == id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => controller.bankId.value = id,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        color: aktif ? kPrimaryColor.withOpacity(0.06) : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: aktif ? kPrimaryColor : const Color(0xFFE2E8F0), width: aktif ? 1.5 : 1),
                      ),
                      child: Row(
                        children: [
                          Icon(aktif ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                              color: aktif ? kPrimaryColor : kSlate500, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(teksDari(b['perusahaan']),
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: kSlate900)),
                                Text('${teksDari(b['nama_rekening'])} • ${teksDari(b['no_rekening'])}',
                                    style: const TextStyle(fontSize: 12, color: kSlate500)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              SalesSectionTitle(
                'Produk (${controller.produk.length})',
                ikon: Icons.inventory_2_outlined,
              ),
              if (controller.produk.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 22),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Column(
                    children: [
                      Icon(Icons.add_shopping_cart_rounded, size: 36, color: kSlate500),
                      SizedBox(height: 6),
                      Text('Belum ada produk', style: TextStyle(fontWeight: FontWeight.w800, color: kSlate700)),
                      Text('Tambahkan produk yang ditawarkan.', style: TextStyle(fontSize: 12, color: kSlate500)),
                    ],
                  ),
                ),
              ...List.generate(controller.produk.length, (i) => _KartuProduk(c: controller, i: i)),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: controller.tambahProduk,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Tambah produk', style: TextStyle(fontWeight: FontWeight.w800)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: kPrimaryColor,
                  side: const BorderSide(color: kPrimaryColor, width: 1.2),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class _KartuProduk extends StatelessWidget {
  const _KartuProduk({required this.c, required this.i});

  final QuotationFormController c;
  final int i;

  @override
  Widget build(BuildContext context) {
    final p = c.produk[i];
    return Padding(
      key: ObjectKey(p),
      padding: const EdgeInsets.only(bottom: 12),
      child: SalesCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: kPrimaryColor.withOpacity(0.1), shape: BoxShape.circle),
                  child: Text('${i + 1}',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: kPrimaryColor)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.kode, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: kSlate500)),
                      Text(p.nama, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kSlate900)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus',
                  onPressed: () => c.hapusProduk(p),
                  icon: const Icon(Icons.delete_outline_rounded, color: kMerah),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  SalesTextField(label: 'Description', controller: p.cDesc, maxLength: 255),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _Angka(
                            label: 'Quantity${p.satuan.isEmpty ? '' : ' (${p.satuan})'}',
                            controller: p.cQty,
                            wajib: true,
                            onChanged: (_) => c.qtyBerubah(p)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _Angka(
                            label: 'Unit price (Rp)',
                            controller: p.cPrice,
                            wajib: true,
                            onChanged: (_) => c.hargaBerubah(p)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _Angka(label: 'Minimum order', controller: p.cMoq, onChanged: (_) {}),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Obx(() => SalesPickerField(
                              label: 'Tax',
                              nilai: '${fmtAngka(p.tax.value)}%',
                              wajib: true,
                              onTap: () async {
                                final h = await pilihDariDaftar<Map<String, dynamic>>(
                                    judul: 'Tax', data: c.listTax, label: (e) => teksDari(e['label']));
                                if (h != null) p.tax.value = angkaDari(h['nilai']);
                              },
                            )),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Obx(() => Row(
                        children: [
                          const Text('Subtotal', style: TextStyle(fontSize: 12, color: kSlate500)),
                          const Spacer(),
                          Text(fmtRupiah(p.subtotal.value),
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: kSlate900)),
                        ],
                      )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// isian angka dengan pemisah ribuan (titik) & desimal koma
class _Angka extends StatelessWidget {
  const _Angka({required this.label, required this.controller, required this.onChanged, this.wajib = false});

  final String label;
  final TextEditingController controller;
  final Function(String) onChanged;
  final bool wajib;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SalesFieldLabel(label, wajib: wajib),
        TextFormField(
          controller: controller,
          onChanged: onChanged,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [RibuanFormatter()],
          validator: (v) => wajib && (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: kSlate900),
          decoration: InputDecoration(
            hintText: '0',
            hintStyle: TextStyle(color: Colors.grey.shade400),
            filled: true,
            fillColor: kSlate50,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0))),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kPrimaryColor, width: 1.4)),
            errorBorder:
                OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kMerah)),
            focusedErrorBorder:
                OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kMerah)),
          ),
        ),
      ],
    );
  }
}
