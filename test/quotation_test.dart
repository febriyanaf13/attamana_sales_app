// VERSI 76: widget test Quotation & Approval Quotation dengan provider tiruan (tanpa server).
// Data tiruan = jawaban asli API dari database lokal (attamana_last.sql): test/fixtures/quotation_api.json.
// Jalankan: flutter test test/quotation_test.dart
// Contoh tampilan (PNG, opsional): BUAT_CONTOH=1 flutter test test/quotation_test.dart --update-goldens -> test/goldens/*.png

import 'dart:convert';
import 'dart:io';

import 'package:attamana_salles_app/app/modules/quotation/controllers/quotation_approval_controller.dart';
import 'package:attamana_salles_app/app/modules/quotation/controllers/quotation_controller.dart';
import 'package:attamana_salles_app/app/modules/quotation/controllers/quotation_form_controller.dart';
import 'package:attamana_salles_app/app/modules/quotation/providers/quotation_provider.dart';
import 'package:attamana_salles_app/app/modules/quotation/views/quotation_approval_view.dart';
import 'package:attamana_salles_app/app/modules/quotation/views/quotation_detail_view.dart';
import 'package:attamana_salles_app/app/modules/quotation/views/quotation_form_view.dart';
import 'package:attamana_salles_app/app/modules/quotation/views/quotation_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

final Map<String, dynamic> fx =
    Map<String, dynamic>.from(jsonDecode(File('test/fixtures/quotation_api.json').readAsStringSync()) as Map);

class _Tiruan extends QuotationProvider {
  final dikirim = <String, dynamic>{};

  Response _ok(dynamic b) => Response(statusCode: 200, body: b);

  @override
  Future<Response> getList(Map<String, String> query) async => _ok(fx['list']);

  @override
  Future<Response> getApproval(Map<String, String> query) async => _ok(fx['approval']);

  @override
  Future<Response> getJumlahApproval() async => _ok({'success': true, 'menunggu': fx['approval']['total']});

  @override
  Future<Response> getDetail(int id) async => _ok(fx['detail']);

  @override
  Future<Response> getMaster() async => _ok(fx['master']);

  @override
  Future<Response> getCustomer(String cari) async => _ok(fx['customer']);

  @override
  Future<Response> getProduk(String cari) async => _ok(fx['produk']);

  @override
  Future<Response> simpan(Map<String, dynamic> body) async {
    dikirim['simpan'] = body;
    return _ok({'success': true, 'message': 'ok', 'data': {'quotation_id': 1, 'quotation_number': 'QR12260003'}});
  }

  @override
  Future<Response> putuskan(String status, String catatan, List<Map<String, dynamic>> data) async {
    dikirim['putuskan'] = {'status': status, 'catatan': catatan, 'data': data};
    return _ok({
      'success': true,
      'message': '${data.length} quotation di-approve.',
      'berhasil': data.length,
      'gagal': 0,
      'menunggu': 4,
      'data': data
          .map((d) => {'quotation_id': d['quotation_id'], 'quotation_number': 'Q${d['quotation_id']}', 'ok': true, 'pesan': 'di-approve.'})
          .toList(),
    });
  }
}

/// server tanpa route quotation (paket web v76 belum terpasang / route belum di-clear):
/// Laravel menjawab HTTP 404 dengan {"message": ""}
class _Server404 extends QuotationProvider {
  Response get _404 => const Response(statusCode: 404, body: {'message': ''});

  @override
  Future<Response> getMaster() async => _404;

  @override
  Future<Response> getList(Map<String, String> query) async => _404;
}

final bool _buatContoh = Platform.environment.containsKey('BUAT_CONTOH');

/// gambar contoh tampilan hanya dibuat bila BUAT_CONTOH diset (golden bergantung font & mesin)
Future<void> _contoh(Finder f, String nama) async {
  if (_buatContoh) await expectLater(f, matchesGoldenFile(nama));
}

Future<void> _font() async {
  if (!_buatContoh) return;
  final dir = '${Platform.environment['FLUTTER_ROOT'] ?? '/home/user/flutter'}/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final f in ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Black.ttf']) {
    roboto.addFont(Future.value(ByteData.view(File('$dir/$f').readAsBytesSync().buffer)));
  }
  await roboto.load();
  // teks RichText (label isian) tidak mewarisi tema -> memakai font bawaan test; ganti dengan Roboto untuk contoh tampilan
  final bawaan = FontLoader('FlutterTest')
    ..addFont(Future.value(ByteData.view(File('$dir/Roboto-Bold.ttf').readAsBytesSync().buffer)));
  await bawaan.load();
  final ikon = FontLoader('MaterialIcons')
    ..addFont(Future.value(ByteData.view(File('$dir/MaterialIcons-Regular.otf').readAsBytesSync().buffer)));
  await ikon.load();
}

Future<void> _ukuran(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  late _Tiruan tiruan;

  setUpAll(_font);

  setUp(() {
    Get.reset();
    Get.testMode = true;
    tiruan = _Tiruan();
    QuotationProvider.pabrik = () => tiruan;
  });

  testWidgets('daftar quotation: kartu, chip status dengan jumlah', (tester) async {
    await _ukuran(tester);
    Get.put(QuotationController());
    await tester.pumpWidget(const GetMaterialApp(home: QuotationView()));
    await tester.pumpAndSettle();
    expect(find.text('Quotation'), findsWidgets);
    expect(find.text('HILTON BANDUNG'), findsOneWidget);
    expect(find.textContaining('Menunggu'), findsWidgets);
    expect(find.text('Quotation baru'), findsOneWidget);
    await _contoh(find.byType(QuotationView), 'goldens/quotation_list.png');
  });

  testWidgets('approval: pilih semua lalu approve, available date masing-masing terkirim', (tester) async {
    await _ukuran(tester);
    Get.put(QuotationApprovalController());
    await tester.pumpWidget(const GetMaterialApp(home: QuotationApprovalView()));
    await tester.pumpAndSettle();
    expect(find.text('6 menunggu approval'), findsOneWidget);
    // pilih 2 kartu pertama
    await tester.tap(find.text('NDC RESORT AND SPA'));
    await tester.tap(find.text('SANDAT MAS ULUWATU'));
    await tester.pumpAndSettle();
    expect(find.text('2 quotation dipilih'), findsOneWidget);
    expect(find.text('Approve (2)'), findsOneWidget);
    await _contoh(find.byType(QuotationApprovalView), 'goldens/quotation_approval.png');

    await tester.tap(find.text('Pilih semua'));
    await tester.pumpAndSettle();
    expect(find.text('6 quotation dipilih'), findsOneWidget);
    await tester.tap(find.text('Approve (6)'));
    await tester.pumpAndSettle();
    expect(find.text('Approve 6 quotation'), findsWidgets);
    expect(find.text('Masing-masing'), findsOneWidget);
    await _contoh(find.byType(MaterialApp), 'goldens/quotation_approve_sheet.png');

    // tanpa notes -> ditolak di aplikasi
    await tester.ensureVisible(find.text('Approve 6 quotation').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve 6 quotation').last);
    await tester.pumpAndSettle();
    expect(find.text('Notes wajib diisi.'), findsOneWidget);
    expect(tiruan.dikirim['putuskan'], isNull);

    await tester.tap(find.text('Harga sesuai'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Approve 6 quotation').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve 6 quotation').last);
    await tester.pumpAndSettle();
    final kirim = tiruan.dikirim['putuskan'] as Map;
    expect(kirim['status'], 'APPROVE');
    expect(kirim['catatan'], 'Harga sesuai');
    final data = kirim['data'] as List;
    expect(data.length, 6);
    // masing-masing: tanggal quotation sendiri (QR12260001: 2026-12-07 s/d 2027-06-30)
    final q1304 = data.firstWhere((d) => d['quotation_id'] == 1304);
    expect(q1304['valid_date_start'], '2026-12-07');
    expect(q1304['valid_date_end'], '2027-06-30');
    expect(find.text('6 quotation di-approve.'), findsOneWidget);
    expect(QuotationBadge.menunggu.value, 4);
    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
  });

  testWidgets('approval: samakan available date untuk semua', (tester) async {
    await _ukuran(tester);
    Get.put(QuotationApprovalController());
    await tester.pumpWidget(const GetMaterialApp(home: QuotationApprovalView()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('NDC RESORT AND SPA'));
    await tester.tap(find.text('SANDAT MAS ULUWATU'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve (2)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Samakan semua'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('6 bulan'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, 'OK lanjut');
    await tester.ensureVisible(find.text('Approve 2 quotation').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve 2 quotation').last);
    await tester.pumpAndSettle();
    final data = (tiruan.dikirim['putuskan'] as Map)['data'] as List;
    // tanggal awal = tanggal quotation pertama (2026-10-05), 6 bulan -> 2027-04-04
    expect(data.map((d) => '${d['valid_date_start']}|${d['valid_date_end']}').toSet(), {'2026-10-05|2027-04-04'});
    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();
  });

  testWidgets('detail quotation untuk approver: tombol approve / not approve', (tester) async {
    await _ukuran(tester);
    await tester.pumpWidget(const GetMaterialApp(home: QuotationDetailView(quotationId: 1304)));
    await tester.pumpAndSettle();
    expect(find.text('QR12260001'), findsOneWidget);
    expect(find.text('Approve'), findsOneWidget);
    expect(find.text('Not approve'), findsOneWidget);
    await _contoh(find.byType(QuotationDetailView), 'goldens/quotation_detail.png');
    await tester.scrollUntilVisible(find.text('AMENITIES POUCH SET AZANA'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('AMENITIES POUCH SET AZANA'), findsOneWidget);
  });

  testWidgets('form quotation: customer mengisi alamat & term, qty -> minimum order, simpan', (tester) async {
    await _ukuran(tester);
    final c = QuotationFormController();
    Get.put<QuotationFormController>(c);
    await tester.pumpWidget(const GetMaterialApp(home: QuotationFormView()));
    await tester.pumpAndSettle();
    // revisi v76: tidak ada field Sales; sales = user yang login (ditentukan server, sama dengan web)
    expect(find.text('Sales'), findsNothing);
    expect(c.bankId.value, 18); // bank FAJ tercentang seperti web

    await tester.tap(find.text('Cari & pilih customer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('HILTON BANDUNG'));
    await tester.pumpAndSettle();
    expect(c.customerId.value, 188);
    expect(c.paymentTerm.value, '30');
    expect(c.cDelivery.text, contains('Cokroaminoto'));

    await tester.enterText(find.widgetWithText(TextFormField, 'Price FCA based on (contoh: Semarang)'), 'Semarang');
    c.lead.value = '21';
    final tambah = c.tambahProduk();
    await tester.pumpAndSettle();
    await tester.tap(find.text('AMENITIES POUCH SET AZANA'));
    await tester.pumpAndSettle();
    await tambah;
    expect(c.produk.length, 1);
    final p = c.produk.first;
    final fQty = find.byWidgetPredicate((w) => w is TextField && w.controller == p.cQty);
    await tester.scrollUntilVisible(fQty, 400, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.enterText(fQty, '1500');
    await tester.pumpAndSettle();
    expect(p.cQty.text, '1.500');
    expect(p.cMoq.text, '1.500'); // web: quantity -> minimum order
    p.cPrice.text = '2.350,5';
    c.hargaBerubah(p);
    await tester.pumpAndSettle();
    expect(c.total, 1500 * 2350.5);
    await _contoh(find.byType(QuotationFormView), 'goldens/quotation_form.png');

    final ok = await c.simpan();
    expect(ok, isTrue);
    final b = tiruan.dikirim['simpan'] as Map;
    expect(b.containsKey('sales_id'), isFalse);
    expect(b['customer_id'], '188');
    expect(b['payment_terms'], '30');
    expect(b['delivery_lead_time'], '21');
    expect(b['bank_id'], '18');
    final it = (b['items'] as List).first as Map;
    expect(it['qty'], '1500');
    expect(it['price'], '2350.5');
    expect(it['minimum_order'], '1500');
    expect(it['tax'], 11.0);
  });

  testWidgets('server belum punya API quotation (404 tanpa pesan): form tidak tampil kosong, pesan jelas', (tester) async {
    await _ukuran(tester);
    QuotationProvider.pabrik = () => _Server404();
    Get.put<QuotationFormController>(QuotationFormController());
    await tester.pumpWidget(const GetMaterialApp(home: QuotationFormView()));
    await tester.pumpAndSettle();
    expect(find.text('Cari & pilih customer'), findsNothing);
    expect(find.textContaining('belum aktif di server (HTTP 404)'), findsOneWidget);
  });
}
