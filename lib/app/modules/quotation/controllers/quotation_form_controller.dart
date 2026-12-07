import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../components/custom_dialog.dart';
import '../../../style/colors.dart';
import '../../sales_module/shared/sales_ui.dart';
import '../providers/quotation_provider.dart';

/// angka isian: "1.500,5" -> "1500.5" (titik = ribuan, koma = desimal)
String angkaKirim(String teks) => teks.trim().replaceAll('.', '').replaceAll(' ', '').replaceAll(',', '.');

double angkaIsian(String teks) => double.tryParse(angkaKirim(teks)) ?? 0;

/// tampilkan pemisah ribuan saat mengetik (1500000 -> 1.500.000); koma untuk desimal
class RibuanFormatter extends TextInputFormatter {
  RibuanFormatter({this.desimal = true});

  final bool desimal;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    var t = newValue.text.replaceAll('.', '');
    if (!desimal) t = t.replaceAll(',', '');
    if (t.isEmpty) return newValue.copyWith(text: '');
    if (!RegExp(r'^\d*(,\d{0,4})?$').hasMatch(t)) return oldValue;
    final bagian = t.split(',');
    var bulat = bagian[0].replaceFirst(RegExp(r'^0+(?=\d)'), '');
    final buf = StringBuffer();
    for (var i = 0; i < bulat.length; i++) {
      if (i > 0 && (bulat.length - i) % 3 == 0) buf.write('.');
      buf.write(bulat[i]);
    }
    final hasil = bagian.length > 1 ? '${buf.toString()},${bagian[1]}' : buf.toString();
    return TextEditingValue(text: hasil, selection: TextSelection.collapsed(offset: hasil.length));
  }
}


/// satu baris produk di form
class BarisProduk {
  BarisProduk({required this.productId, required this.kode, required this.nama, required this.satuan, double tax = 11}) {
    this.tax.value = tax;
  }

  final int productId;
  final String kode;
  final String nama;
  final String satuan;
  final cDesc = TextEditingController();
  final cQty = TextEditingController();
  final cPrice = TextEditingController();
  final cMoq = TextEditingController(text: '0');
  final tax = 11.0.obs;
  final subtotal = 0.0.obs;

  void hitung() => subtotal.value = angkaIsian(cQty.text) * angkaIsian(cPrice.text);

  void dispose() {
    cDesc.dispose();
    cQty.dispose();
    cPrice.dispose();
    cMoq.dispose();
  }
}

/// VERSI 76: form Quotation baru — isian & aturan sama dengan Create Quotation di web
/// (sales, customer + alamat, tanggal, available date, payment terms, tax inclusive, price FCA, delivery lead time, bank, produk).
class QuotationFormController extends GetxController {
  final formKey = GlobalKey<FormState>();
  final cTanggal = TextEditingController(text: ymd(DateTime.now()));
  final cMulai = TextEditingController(text: ymd(DateTime.now()));
  final cAkhir = TextEditingController(text: ymd(DateTime.now()));
  final cInvoice = TextEditingController();
  final cDelivery = TextEditingController();
  final cFob = TextEditingController();
  final cLeadCustom = TextEditingController();

  var salesId = 0.obs;
  var salesNama = ''.obs;
  var customerId = 0.obs;
  var customerNama = ''.obs;
  var customerKota = ''.obs;
  var paymentTerm = ''.obs; // hari (nilai yang disimpan, sama dengan web)
  var inclusiveTax = false.obs;
  var lead = ''.obs; // 15 / 21 / CUSTOM
  var bankId = 0.obs;
  var versiTanggal = 0.obs;

  var listSales = <Map<String, dynamic>>[].obs;
  var listTerm = <Map<String, dynamic>>[].obs;
  var listTax = <Map<String, dynamic>>[].obs;
  var listLead = <Map<String, dynamic>>[].obs;
  var listBank = <Map<String, dynamic>>[].obs;
  var produk = <BarisProduk>[].obs;
  double taxDefault = 11;

  var isLoading = true.obs;
  var isSaving = false.obs;
  var gagalMuat = ''.obs;

  final _provider = QuotationProvider.baru();

  @override
  void onInit() {
    super.onInit();
    muatMaster();
  }

  @override
  void onClose() {
    for (final p in produk) {
      p.dispose();
    }
    super.onClose();
  }

  Future<void> muatMaster() async {
    isLoading.value = true;
    gagalMuat.value = '';
    final r = await _provider.getMaster();
    isLoading.value = false;
    if (!(r.status.isOk && r.body is Map && r.body['success'] == true)) {
      gagalMuat.value = r.status.connectionError
          ? 'Jaringan internet bermasalah, silahkan cek koneksi internet!'
          : (r.body is Map ? '${r.body['message'] ?? r.body['status'] ?? 'Data form gagal dimuat'}' : 'Data form gagal dimuat');
      return;
    }
    final d = Map<String, dynamic>.from(r.body['data']);
    List<Map<String, dynamic>> daftar(String k) =>
        (d[k] is List ? d[k] as List : []).map((e) => Map<String, dynamic>.from(e)).toList();
    listSales.value = daftar('sales');
    listTerm.value = daftar('payment_terms');
    listTax.value = daftar('tax');
    listLead.value = daftar('delivery_lead_time');
    listBank.value = daftar('bank');
    taxDefault = angkaDari(d['tax_default']);
    bankId.value = intDari(d['bank_default']);
    final sd = intDari(d['sales_default']);
    final s = listSales.firstWhereOrNull((e) => intDari(e['sales_id']) == sd) ?? (listSales.length == 1 ? listSales.first : null);
    if (s != null) {
      salesId.value = intDari(s['sales_id']);
      salesNama.value = teksDari(s['nama']);
    }
    if (teksDari(d['tanggal_hari_ini']).isNotEmpty) {
      cTanggal.text = teksDari(d['tanggal_hari_ini']);
      cMulai.text = cTanggal.text;
      cAkhir.text = cTanggal.text;
      versiTanggal.value++;
    }
  }

  bool get bisaPilihSales => listSales.length > 1;

  String get labelTerm {
    final t = listTerm.firstWhereOrNull((e) => teksDari(e['hari']) == paymentTerm.value);
    return t == null ? (paymentTerm.value.isEmpty ? '' : '${paymentTerm.value} hari') : teksDari(t['nama']);
  }

  String get labelLead {
    final t = listLead.firstWhereOrNull((e) => teksDari(e['kode']) == lead.value);
    return t == null ? '' : teksDari(t['label']);
  }

  double get total => produk.fold(0.0, (a, p) => a + p.subtotal.value);

  String labelTax(double v) {
    final t = listTax.firstWhereOrNull((e) => angkaDari(e['nilai']) == v);
    return t == null ? '${fmtAngka(v)}%' : teksDari(t['label']);
  }

  /// web: mengganti tanggal quotation ikut mengganti available date awal & akhir
  void tanggalBerubah() {
    cMulai.text = cTanggal.text;
    cAkhir.text = cTanggal.text;
    versiTanggal.value++;
  }

  // ------------------------------------------------------------------ pilihan

  Future<void> pilihSales() async {
    final h = await pilihDariDaftar<Map<String, dynamic>>(
        judul: 'Pilih sales', data: listSales, label: (e) => teksDari(e['nama']), subLabel: (e) => teksDari(e['nik']));
    if (h == null) return;
    salesId.value = intDari(h['sales_id']);
    salesNama.value = teksDari(h['nama']);
  }

  Future<void> pilihTerm() async {
    final h = await pilihDariDaftar<Map<String, dynamic>>(
        judul: 'Payment terms', data: listTerm, label: (e) => teksDari(e['nama']), subLabel: (e) => '${teksDari(e['hari'])} hari');
    if (h != null) paymentTerm.value = teksDari(h['hari']);
  }

  Future<void> pilihLead() async {
    final h = await pilihDariDaftar<Map<String, dynamic>>(
        judul: 'Delivery lead time', data: listLead, label: (e) => teksDari(e['label']));
    if (h == null) return;
    lead.value = teksDari(h['kode']);
    if (lead.value != 'CUSTOM') cLeadCustom.clear();
  }

  /// cari di server (debounce) dalam bottom sheet; ditutup dengan Navigator (lihat catatan v75 soal Get.back & snackbar)
  Future<Map<String, dynamic>?> _cariServer({
    required String judul,
    required String hint,
    required Future<Response> Function(String) cari,
    required Widget Function(BuildContext, Map<String, dynamic>) baris,
  }) {
    final hasil = <Map<String, dynamic>>[].obs;
    final loading = false.obs;
    int nomor = 0;
    Future<void> jalankan(String q) async {
      final n = ++nomor;
      loading.value = true;
      final r = await cari(q);
      if (n != nomor) return;
      loading.value = false;
      if (r.status.isOk && r.body is Map && r.body['data'] is List) {
        hasil.value = (r.body['data'] as List).map((e) => Map<String, dynamic>.from(e)).toList();
      }
    }

    final tunda = ''.obs;
    final w = debounce(tunda, (String v) => jalankan(v), time: const Duration(milliseconds: 350));
    jalankan('');
    return Get.bottomSheet<Map<String, dynamic>>(
      Builder(
        builder: (ctx) => Container(
          height: Get.height * 0.82,
          decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                  width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
                child: Row(
                  children: [
                    Expanded(child: Text(judul, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kSlate900))),
                    IconButton(onPressed: () => Navigator.of(ctx).pop(), icon: const Icon(Icons.close_rounded)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  autofocus: true,
                  onChanged: (v) => tunda.value = v,
                  decoration: InputDecoration(
                    hintText: hint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: kSlate50,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              Obx(() => loading.isTrue
                  ? const LinearProgressIndicator(minHeight: 2, color: kPrimaryColor)
                  : const SizedBox(height: 2)),
              Expanded(
                child: Obx(() => hasil.isEmpty && loading.isFalse
                    ? const Center(child: Text('Tidak ada data', style: TextStyle(color: kSlate500)))
                    : ListView.separated(
                        itemCount: hasil.length,
                        separatorBuilder: (_, __) => const Divider(height: 1, indent: 20, endIndent: 20),
                        itemBuilder: (_, i) => InkWell(
                          onTap: () => Navigator.of(ctx).pop(hasil[i]),
                          child: baris(ctx, hasil[i]),
                        ),
                      )),
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    ).whenComplete(() => w.dispose());
  }

  Future<void> pilihCustomer() async {
    final c = await _cariServer(
      judul: 'Pilih customer',
      hint: 'Cari nama hotel / corporate / kota...',
      cari: _provider.getCustomer,
      baris: (_, e) => ListTile(
        title: Text(teksDari(e['nama']), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        subtitle: Text([teksDari(e['corporate']), teksDari(e['kota'])].where((x) => x.isNotEmpty).join(' • '),
            style: const TextStyle(fontSize: 12)),
      ),
    );
    if (c == null) return;
    customerId.value = intDari(c['customer_id']);
    customerNama.value = teksDari(c['nama']);
    customerKota.value = teksDari(c['kota']);
    // web: alamat tagihan, alamat kirim & payment terms diisi otomatis dari data customer
    cInvoice.text = teksDari(c['alamat_tagihan']);
    cDelivery.text = teksDari(c['alamat_kirim']);
    final term = teksDari(c['payment_terms']);
    if (listTerm.any((e) => teksDari(e['hari']) == term)) paymentTerm.value = term;
  }

  Future<void> tambahProduk() async {
    final p = await _cariServer(
      judul: 'Tambah produk',
      hint: 'Cari kode / nama produk...',
      cari: _provider.getProduk,
      baris: (_, e) => ListTile(
        leading: const CircleAvatar(
            radius: 18, backgroundColor: kSlate100, child: Icon(Icons.inventory_2_outlined, size: 18, color: kSlate500)),
        title: Text(teksDari(e['nama']), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
        subtitle: Text('${teksDari(e['kode'])}${teksDari(e['satuan']).isEmpty ? '' : ' • ${teksDari(e['satuan'])}'}',
            style: const TextStyle(fontSize: 12)),
      ),
    );
    if (p == null) return;
    produk.add(BarisProduk(
        productId: intDari(p['product_id']),
        kode: teksDari(p['kode']),
        nama: teksDari(p['nama']),
        satuan: teksDari(p['satuan']),
        tax: taxDefault));
  }

  void hapusProduk(BarisProduk p) {
    produk.remove(p);
    p.dispose();
  }

  /// web: quantity diubah -> minimum order ikut = quantity
  void qtyBerubah(BarisProduk p) {
    p.cMoq.text = p.cQty.text;
    p.hitung();
  }

  void hargaBerubah(BarisProduk p) {
    p.hitung();
  }

  // ------------------------------------------------------------------ simpan

  String? _cek() {
    if (salesId.value == 0) return 'Sales wajib dipilih.';
    if (customerId.value == 0) return 'Customer wajib dipilih.';
    if (cMulai.text.isEmpty || cAkhir.text.isEmpty) return 'Available date wajib diisi.';
    if (cMulai.text.compareTo(cAkhir.text) > 0) return 'Available date akhir tidak boleh sebelum tanggal awal.';
    if (paymentTerm.value.isEmpty) return 'Payment terms wajib dipilih.';
    if (cFob.text.trim().isEmpty) return 'Price FCA wajib diisi.';
    if (lead.value.isEmpty) return 'Delivery lead time wajib dipilih.';
    if (lead.value == 'CUSTOM' && (int.tryParse(cLeadCustom.text.trim()) ?? 0) <= 0) {
      return 'Isi jumlah hari delivery lead time custom.';
    }
    if (bankId.value == 0) return 'Bank wajib dipilih.';
    if (produk.isEmpty) return 'Tambahkan minimal 1 produk.';
    for (var i = 0; i < produk.length; i++) {
      final p = produk[i];
      if (angkaIsian(p.cQty.text) <= 0) return 'Quantity produk ${i + 1} (${p.nama}) wajib diisi.';
      if (p.cPrice.text.trim().isEmpty) return 'Unit price produk ${i + 1} (${p.nama}) wajib diisi.';
    }
    return null;
  }

  /// true bila tersimpan (halaman form ditutup oleh view)
  Future<bool> simpan() async {
    final valid = formKey.currentState?.validate() ?? false;
    final salah = _cek();
    if (!valid || salah != null) {
      dialogWarning('Belum lengkap', salah ?? 'Lengkapi isian yang ditandai merah.');
      return false;
    }
    isSaving.value = true;
    final r = await _provider.simpan({
      'sales_id': '${salesId.value}',
      'customer_id': '${customerId.value}',
      'quotation_date': cTanggal.text,
      'valid_date_start': cMulai.text,
      'valid_date_end': cAkhir.text,
      'invoice_address': cInvoice.text.trim(),
      'delivery_address': cDelivery.text.trim(),
      'payment_terms': paymentTerm.value,
      'inclusive_tax': inclusiveTax.isTrue ? '1' : '0',
      'ref_fob': cFob.text.trim(),
      'delivery_lead_time': lead.value,
      'delivery_lead_custom': cLeadCustom.text.trim(),
      'bank_id': '${bankId.value}',
      'items': produk
          .map((p) => {
                'product_id': p.productId,
                'description': p.cDesc.text.trim(),
                'qty': angkaKirim(p.cQty.text),
                'price': angkaKirim(p.cPrice.text),
                'tax': p.tax.value,
                'minimum_order': p.cMoq.text.trim().isEmpty ? '0' : angkaKirim(p.cMoq.text),
              })
          .toList(),
    });
    isSaving.value = false;
    final body = r.body;
    if (r.status.isOk && body is Map && body['success'] == true) {
      return true;
    }
    if (r.status.connectionError) {
      dialogError('Tidak ada koneksi', 'Jaringan internet bermasalah, quotation belum tersimpan. Coba lagi.');
    } else {
      dialogWarning('Gagal menyimpan',
          body is Map ? '${body['message'] ?? body['status'] ?? 'Quotation gagal disimpan'}' : 'Quotation gagal disimpan');
    }
    return false;
  }
}
