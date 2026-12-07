// VERSI 78: widget test halaman Approval Kunjungan dengan provider tiruan (tanpa server).
// Data tiruan = jawaban asli API GET approval_kunjungan (role SALES SUPPORT) dan status=RIWAYAT (SALES MANAGER)
// dari database lokal (attamana_last.sql + beberapa jadwal contoh).
// Jalankan: flutter test test/approval_kunjungan_test.dart

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'package:attamana_salles_app/app/modules/approval_kunjungan/providers/approval_kunjungan_provider.dart';
import 'package:attamana_salles_app/app/modules/approval_kunjungan/views/approval_kunjungan_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

const _menunggu = r'''{"success": true, "message": "Berhasil", "role": "SALES SUPPORT", "lingkup": "SEMUA", "status": "MENUNGGU", "jumlah": {"jadwal": 7, "lokasi": 1, "total": 8}, "total": 7, "sales": [{"sales_id": 499, "nama_sales": "ALVIN YUNIAN FIRDAUZ, S.H", "jumlah": 1, "data": [{"kunjungan_id": 8015, "tgl_awal": "2026-12-05", "nama_customer": "ABIA VILLA", "jenis": "VISIT CUSTOMER", "notulen": "Kunjungan rutin", "lokasi": "Abia Villa", "sales_id": 499, "nama_sales": "ALVIN YUNIAN FIRDAUZ, S.H", "nama_pendamping": "", "status_pendamping": "", "status": "CHECK IN", "status_label": "CHECK IN · MENUNGGU APPROVAL", "status_approval": "MENUNGGU APPROVAL", "alasan_tolak": "", "approval_time": "", "sudah_checkin": true, "ada_perubahan_lokasi": true, "diajukan_ulang": false, "tindak_lanjut": false, "modified": "2026-12-06 17:25:07"}]}, {"sales_id": 456, "nama_sales": "FAUSTINA MAUREEN WIDJOJO", "jumlah": 3, "data": [{"kunjungan_id": 8013, "tgl_awal": "2026-12-06", "nama_customer": "ABIA VILLA", "jenis": "VISIT CUSTOMER", "notulen": "Negosiasi harga", "lokasi": "Hotel Indonesia Kempinski", "sales_id": 456, "nama_sales": "FAUSTINA MAUREEN WIDJOJO", "nama_pendamping": "", "status_pendamping": "", "status": "MENUNGGU APPROVAL", "status_label": "MENUNGGU APPROVAL", "status_approval": "MENUNGGU APPROVAL", "alasan_tolak": "", "approval_time": "", "sudah_checkin": false, "ada_perubahan_lokasi": false, "diajukan_ulang": false, "tindak_lanjut": false, "modified": "2026-12-06 17:25:07"}, {"kunjungan_id": 8007, "tgl_awal": "2026-12-08", "nama_customer": "ABIA VILLA", "jenis": "VISIT CUSTOMER", "notulen": "Follow up", "lokasi": "Hotel B", "sales_id": 456, "nama_sales": "FAUSTINA MAUREEN WIDJOJO", "nama_pendamping": "", "status_pendamping": "", "status": "MENUNGGU APPROVAL", "status_label": "MENUNGGU APPROVAL", "status_approval": "MENUNGGU APPROVAL", "alasan_tolak": "", "approval_time": "", "sudah_checkin": false, "ada_perubahan_lokasi": false, "diajukan_ulang": false, "tindak_lanjut": false, "modified": "2026-12-06 17:18:52"}, {"kunjungan_id": 8014, "tgl_awal": "2026-12-09", "nama_customer": "GRAND SEMINYAK", "jenis": "DEMO PRODUK", "notulen": "Demo sample sandal", "lokasi": "Grand Seminyak, Bali", "sales_id": 456, "nama_sales": "FAUSTINA MAUREEN WIDJOJO", "nama_pendamping": "", "status_pendamping": "", "status": "MENUNGGU APPROVAL", "status_label": "MENUNGGU APPROVAL", "status_approval": "MENUNGGU APPROVAL", "alasan_tolak": "", "approval_time": "", "sudah_checkin": false, "ada_perubahan_lokasi": false, "diajukan_ulang": false, "tindak_lanjut": false, "modified": "2026-12-06 17:25:07"}]}, {"sales_id": 438, "nama_sales": "FEBRIYANTI LUMBAN GAOL", "jumlah": 3, "data": [{"kunjungan_id": 8011, "tgl_awal": "2026-12-07", "nama_customer": "PUTRI DUYUNG ANCOL", "jenis": "VISIT CUSTOMER", "notulen": "Presentasi amenities baru", "lokasi": "Putri Duyung Ancol, Jl. Lodan Timur 7", "sales_id": 438, "nama_sales": "FEBRIYANTI LUMBAN GAOL", "nama_pendamping": "FAUSTINA MAUREEN WIDJOJO", "status_pendamping": "APPROVE", "status": "MENUNGGU APPROVAL", "status_label": "MENUNGGU APPROVAL", "status_approval": "MENUNGGU APPROVAL", "alasan_tolak": "", "approval_time": "", "sudah_checkin": false, "ada_perubahan_lokasi": false, "diajukan_ulang": false, "tindak_lanjut": false, "modified": "2026-12-06 17:25:07"}, {"kunjungan_id": 8012, "tgl_awal": "2026-12-08", "nama_customer": "KASIH IBU HOSPITAL OFFICE", "jenis": "FOLLOW UP", "notulen": "Follow up penawaran slipper", "lokasi": "Kasih Ibu Hospital, Solo", "sales_id": 438, "nama_sales": "FEBRIYANTI LUMBAN GAOL", "nama_pendamping": "", "status_pendamping": "", "status": "MENUNGGU APPROVAL", "status_label": "MENUNGGU APPROVAL", "status_approval": "MENUNGGU APPROVAL", "alasan_tolak": "", "approval_time": "", "sudah_checkin": false, "ada_perubahan_lokasi": false, "diajukan_ulang": false, "tindak_lanjut": false, "modified": "2026-12-06 17:25:07"}, {"kunjungan_id": 8009, "tgl_awal": "2026-12-12", "nama_customer": "GRAND SEMINYAK", "jenis": "VISIT CUSTOMER", "notulen": "Sudah approve", "lokasi": "Hotel D", "sales_id": 438, "nama_sales": "FEBRIYANTI LUMBAN GAOL", "nama_pendamping": "", "status_pendamping": "", "status": "MENUNGGU APPROVAL", "status_label": "MENUNGGU APPROVAL", "status_approval": "MENUNGGU APPROVAL", "alasan_tolak": "", "approval_time": "", "sudah_checkin": false, "ada_perubahan_lokasi": false, "diajukan_ulang": false, "tindak_lanjut": false, "modified": "2026-12-07 00:19:31"}]}], "lokasi": [{"kunjungan_id": 8015, "tgl_awal": "2026-12-05", "nama_customer": "ABIA VILLA", "jenis": "VISIT CUSTOMER", "notulen": "Kunjungan rutin", "lokasi": "Abia Villa", "sales_id": 499, "nama_sales": "ALVIN YUNIAN FIRDAUZ, S.H", "nama_pendamping": "", "status_pendamping": "", "status": "CHECK IN", "status_label": "CHECK IN · MENUNGGU APPROVAL", "status_approval": "MENUNGGU APPROVAL", "alasan_tolak": "", "approval_time": "", "sudah_checkin": true, "ada_perubahan_lokasi": true, "diajukan_ulang": false, "tindak_lanjut": false, "modified": "2026-12-06 17:25:07", "lokasi_awal": "Abia Villa, Jl. Raya Ubud", "lokasi_baru": "Abia Villa", "alasan_ubah_lokasi": "Client minta bertemu di kantor pusat", "waktu_ubah_lokasi": "2026-12-06 17:25:07", "jumlah_ubah_lokasi": 0, "jarak_checkin": ""}], "radius_meter": 500}''';

const _riwayat = r'''{"success": true, "message": "Berhasil", "role": "SALES MANAGER", "lingkup": "TIM", "status": "RIWAYAT", "jumlah": {"jadwal": 3, "lokasi": 0, "total": 3}, "total": 2, "sales": [{"sales_id": 438, "nama_sales": "FEBRIYANTI LUMBAN GAOL", "jumlah": 2, "data": [{"kunjungan_id": 8008, "tgl_awal": "2026-12-06", "nama_customer": "KASIH IBU HOSPITAL OFFICE", "jenis": "VISIT CUSTOMER", "notulen": "Sudah checkin", "lokasi": "Hotel C", "sales_id": 438, "nama_sales": "FEBRIYANTI LUMBAN GAOL", "nama_pendamping": "", "status_pendamping": "", "status": "CHECK IN", "status_label": "CHECK IN · REJECT", "status_approval": "REJECT", "alasan_tolak": "Lengkapi agenda", "approval_time": "2026-12-07 00:19:21", "sudah_checkin": true, "ada_perubahan_lokasi": false, "diajukan_ulang": false, "tindak_lanjut": false, "modified": "2026-12-07 00:19:21"}, {"kunjungan_id": 8006, "tgl_awal": "2026-12-07", "nama_customer": "GRAND SEMINYAK", "jenis": "VISIT CUSTOMER", "notulen": "ubah catatan saja", "lokasi": "Hotel A", "sales_id": 438, "nama_sales": "FEBRIYANTI LUMBAN GAOL", "nama_pendamping": "", "status_pendamping": "", "status": "APPROVE", "status_label": "APPROVE", "status_approval": "APPROVE", "alasan_tolak": "", "approval_time": "2026-12-07 00:19:21", "sudah_checkin": false, "ada_perubahan_lokasi": false, "diajukan_ulang": false, "tindak_lanjut": false, "modified": "2026-12-07 00:19:27"}]}], "lokasi": [], "radius_meter": 500}''';

class _ProviderTiruan extends ApprovalKunjunganProvider {
  final List<String> panggilan = [];
  List<int> idTerakhir = [];
  String statusTerakhir = '';
  String alasanTerakhir = '';

  @override
  Future<Response> getDaftar(String status) async {
    panggilan.add('daftar:$status');
    return Response(statusCode: 200, body: jsonDecode(status == 'RIWAYAT' ? _riwayat : _menunggu));
  }

  @override
  Future<Response> putuskan(List<int> ids, String status, String alasan) async {
    panggilan.add('putuskan');
    idTerakhir = ids;
    statusTerakhir = status;
    alasanTerakhir = alasan;
    return Response(statusCode: 200, body: {'success': true, 'message': 'Jadwal kunjungan diproses: ${ids.length} jadwal.', 'berhasil': ids.length, 'gagal': 0});
  }

  @override
  Future<Response> putuskanLokasi(List<int> ids, String status, String catatan) async {
    panggilan.add('lokasi');
    idTerakhir = ids;
    statusTerakhir = status;
    alasanTerakhir = catatan;
    return Response(statusCode: 200, body: {'success': true, 'message': 'Perubahan lokasi diproses.', 'berhasil': ids.length, 'gagal': 0});
  }
}

/// font asli (Roboto + ikon Material) supaya ukuran teks sama dengan di HP, bukan font kotak bawaan test
Future<void> _muatFont() async {
  const dir = String.fromEnvironment('FLUTTER_ROOT', defaultValue: '');
  final akar = dir.isNotEmpty ? dir : (Platform.environment['FLUTTER_ROOT'] ?? '');
  if (akar.isEmpty) return;
  final fonts = '$akar/bin/cache/artifacts/material_fonts';
  Future<void> muat(String keluarga, List<String> file) async {
    final l = FontLoader(keluarga);
    for (final f in file) {
      final b = File('$fonts/$f');
      if (b.existsSync()) l.addFont(Future.value(ByteData.view(b.readAsBytesSync().buffer)));
    }
    await l.load();
  }
  await muat('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf', 'Roboto-Black.ttf']);
  await muat('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

Future<_ProviderTiruan> _pasang(WidgetTester tester, {String tab = 'JADWAL'}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final p = _ProviderTiruan();
  await tester.pumpWidget(GetMaterialApp(home: ApprovalKunjunganView(tab: tab, provider: p)));
  await tester.pumpAndSettle();
  return p;
}

void main() {
  setUpAll(_muatFont);

  testWidgets('jadwal dikelompokkan per sales + ringkasan angka', (tester) async {
    final p = await _pasang(tester);
    expect(p.panggilan, ['daftar:MENUNGGU']);
    expect(find.text('ALVIN YUNIAN FIRDAUZ, S.H'), findsOneWidget);
    expect(find.text('FAUSTINA MAUREEN WIDJOJO'), findsOneWidget);
    await expectLater(find.byType(ApprovalKunjunganView), matchesGoldenFile('contoh/approval_kunjungan_jadwal.png'));
    expect(find.text('7 jadwal · 3 sales'), findsOneWidget);
    expect(find.text('Jadwal semua sales'), findsOneWidget);
  });

  testWidgets('pilih semua lalu setujui banyak sekaligus', (tester) async {
    final p = await _pasang(tester);
    await tester.tap(find.text('Pilih semua'));
    await tester.pumpAndSettle();
    expect(find.text('Setujui (7)'), findsOneWidget);
    await expectLater(find.byType(ApprovalKunjunganView), matchesGoldenFile('contoh/approval_kunjungan_pilih_semua.png'));
    await tester.tap(find.text('Setujui (7)'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Setujui').last);
    await tester.pumpAndSettle();
    expect(p.statusTerakhir, 'APPROVE');
    expect(p.idTerakhir.length, 7);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('tolak satu jadwal wajib alasan', (tester) async {
    final p = await _pasang(tester);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Tolak').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Tolak'));
    await tester.pumpAndSettle();
    expect(find.text('Alasan penolakan wajib diisi'), findsOneWidget);
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('contoh/approval_kunjungan_tolak.png'));
    expect(p.panggilan.contains('putuskan'), isFalse);
    await tester.enterText(find.byType(TextField).last, 'Lengkapi agenda kunjungan');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Tolak'));
    await tester.pumpAndSettle();
    expect(p.statusTerakhir, 'REJECT');
    expect(p.idTerakhir.length, 1);
    expect(p.alasanTerakhir, 'Lengkapi agenda kunjungan');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('tab perubahan lokasi & riwayat', (tester) async {
    final p = await _pasang(tester);
    await tester.tap(find.text('Perubahan Lokasi').first);
    await tester.pumpAndSettle();
    expect(find.text('Client minta bertemu di kantor pusat', findRichText: true), findsNothing);
    expect(find.textContaining('Client minta bertemu'), findsOneWidget);
    await expectLater(find.byType(ApprovalKunjunganView), matchesGoldenFile('contoh/approval_kunjungan_lokasi.png'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Setujui').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Setujui').last);
    await tester.pumpAndSettle();
    expect(p.panggilan.contains('lokasi'), isTrue);
    expect(p.statusTerakhir, 'APPROVE');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Riwayat'));
    await tester.pumpAndSettle();
    expect(p.panggilan.last, 'daftar:RIWAYAT');
    expect(find.text('DISETUJUI'), findsWidgets);
    expect(find.text('DITOLAK'), findsWidgets);
    await expectLater(find.byType(ApprovalKunjunganView), matchesGoldenFile('contoh/approval_kunjungan_riwayat.png'));
  });
}
