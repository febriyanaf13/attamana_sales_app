// VERSI 75: widget test form Edit Sample & Pricing dengan provider tiruan (tanpa server).
// Mengulang keluhan "data yang sudah diisi hilang / tidak tampil saat edit":
//  - pilihan di daftar (provinsi, kota, tipe barang, payment term, customer) tidak masuk ke form bila masih ada snackbar
//  - form tidak tertutup setelah tersimpan bila masih ada snackbar
//  - data sample gagal dimuat -> dulu form kosong tetap tampil dan bisa disimpan (menimpa data lama)
//  - pertanyaan spesifikasi gagal dimuat -> dulu simpan menghapus semua jawaban spesifikasi
//  - harga desimal (1500.5) tersimpan menjadi 15005 setiap kali diedit
// Jalankan: flutter test test/sample_form_test.dart

import 'dart:async';

import 'package:attamana_salles_app/app/components/custom_dialog.dart';
import 'package:attamana_salles_app/app/modules/sales_module/shared/sales_ui.dart';
import 'package:attamana_salles_app/app/modules/sample_and_pricing/controllers/sample_form_controller.dart';
import 'package:attamana_salles_app/app/modules/sample_and_pricing/providers/sample_provider.dart';
import 'package:attamana_salles_app/app/modules/sample_and_pricing/views/sample_form_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

Map<String, dynamic> _detail() => {
      'success': true,
      'message': 'berhasil',
      'data': {
        'sample_id': 3, 'kode_sample': 'SR26000001', 'tanggal': '2026-12-03', 'due_date': '2026-12-10',
        'tipe_customer': 'EXISTING', 'customer_id': 89, 'nama_customer': '88 BEKASI',
        'nama_hotel': '88 BEKASI', 'hotel_rating': 3, 'provinsi': 'JAWA BARAT', 'kota': 'BEKASI',
        'lokasi_hotel': 'Jl. Embong Kenongo No.11', 'jumlah_kamar': 120, 'tipe_barang_id': 32, 'tipe_barang': 'SLIPPERS EVA',
        'estimasi_pemakaian_perbulan': 1000, 'target_price': 1800.5, 'payment_terms': 'TERM 30',
        'pic_detail': 'Budi - Purchasing', 'kontak_pic': '0812', 'note': 'catatan lama',
        'jawaban': [
          {'pertanyaan_id': 1, 'pertanyaan': 'Warna', 'jawaban_id': 11, 'jawaban': 'Lainnya', 'isian': 'Merah marun'},
          {'pertanyaan_id': 2, 'pertanyaan': 'Logo', 'jawaban_id': 0, 'jawaban': '', 'isian': 'Bordir logo hotel'},
        ],
        'kompetitor': [
          {'nama_kompetitor': 'PT A', 'harga': 1500.5},
          {'nama_kompetitor': 'PT B', 'harga': 2000},
        ],
        'foto': [],
      },
    };

final _pertanyaan = {
  'success': true,
  'data': [
    {
      'pertanyaan_id': 1, 'pertanyaan': 'Warna', 'tipe': 'PILIHAN',
      'pilihan': [
        {'jawaban_id': 10, 'jawaban': 'Putih', 'perlu_isian': false},
        {'jawaban_id': 11, 'jawaban': 'Lainnya', 'perlu_isian': true},
      ],
    },
    {'pertanyaan_id': 2, 'pertanyaan': 'Logo', 'tipe': 'TEKS', 'pilihan': []},
  ],
};

class _ProviderTiruan extends SampleProvider {
  bool detailGagal = false;
  bool pertanyaanGagal = false;
  int panggilUpdate = 0;
  FormData? terkirim;

  @override
  String get userId => '7';

  @override
  Future<Response> getMaster() async => Response(statusCode: 200, body: {
        'success': true,
        'data': {
          'tipe_barang': [
            {'id': 32, 'nama_tipe': 'SLIPPERS EVA'},
            {'id': 33, 'nama_tipe': 'AMENITIES'},
          ],
          'payment_terms': ['CASH', 'TERM 7', 'TERM 14', 'TERM 30', 'TERM 60'],
        },
      });

  @override
  Future<Response> getProvinsi() async => Response(statusCode: 200, body: {
        'success': true,
        'data': [
          {'provinsi_id': 'p1', 'nama_provinsi': 'JAWA BARAT'},
          {'provinsi_id': 'p2', 'nama_provinsi': 'JAWA TIMUR'},
        ],
      });

  @override
  Future<Response> getKabupaten(String provinsiId) async => Response(statusCode: 200, body: {
        'success': true,
        'data': provinsiId == 'p1'
            ? [{'nama_kabupaten': 'BEKASI'}, {'nama_kabupaten': 'BOGOR'}]
            : [{'nama_kabupaten': 'SURABAYA'}],
      });

  @override
  Future<Response> getDetail(int id) async =>
      detailGagal ? Response(statusCode: null, statusText: 'koneksi') : Response(statusCode: 200, body: _detail());

  @override
  Future<Response> getPertanyaan(int tipeBarangId) async =>
      pertanyaanGagal ? Response(statusCode: null, statusText: 'koneksi') : Response(statusCode: 200, body: _pertanyaan);

  @override
  Future<Response> update(int id, FormData body) async {
    panggilUpdate++;
    terkirim = body;
    return Response(statusCode: 200, body: {'success': true, 'message': 'Sample SR26000001 berhasil diubah'});
  }
}

/// Flutter baru melaporkan peringatan debug "ListTile ... ink splashes may be invisible" untuk bottom sheet
/// pilihDariDaftar yang sudah ada sejak dulu (tampilan tidak diubah di VERSI 75); peringatan itu diabaikan di test ini.
void _abaikanPeringatanListTile() {
  final asli = FlutterError.onError;
  FlutterError.onError = (d) {
    if (d.toString().contains('ink splashes may be invisible')) return;
    asli?.call(d);
  };
  addTearDown(() => FlutterError.onError = asli);
}

String _field(FormData f, String nama) => f.fields.firstWhere((e) => e.key == nama).value;

/// halaman awal dengan tombol yang membuka form edit seperti bukaForm() di aplikasi
Future<_ProviderTiruan> _pasang(WidgetTester tester, {_ProviderTiruan? p, List<bool?>? hasil}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  _abaikanPeringatanListTile();
  final prov = p ?? _ProviderTiruan();
  await tester.pumpWidget(GetMaterialApp(
    home: Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () async {
            final r = await Get.to<bool>(
              () => const SampleFormView(),
              binding: BindingsBuilder(() {
                Get.put<SampleFormController>(SampleFormController(sampleId: 3, provider: prov));
              }),
            );
            hasil?.add(r);
          },
          child: const Text('buka edit'),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('buka edit'));
  await tester.pumpAndSettle();
  return prov;
}

/// gulir form sampai teks terlihat (ListView hanya membangun bagian yang tampil)
Future<void> _lihat(WidgetTester tester, String teks) async {
  final daftar = find.byType(Scrollable).first;
  for (var i = 0; i < 40 && find.text(teks).hitTestable().evaluate().isEmpty; i++) {
    await tester.drag(daftar, const Offset(0, -200));
    await tester.pump();
  }
  expect(find.text(teks).hitTestable(), findsWidgets, reason: teks);
}

Future<void> _tutupSnackbar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => Get.reset());

  test('angkaKirim: ribuan titik, desimal koma / titik', () {
    expect(SampleFormController.angkaKirim('1500.5'), '1500.5');
    expect(SampleFormController.angkaKirim('1500,5'), '1500.5');
    expect(SampleFormController.angkaKirim('1.500.000'), '1500000');
    expect(SampleFormController.angkaKirim('1.500'), '1500');
    expect(SampleFormController.angkaKirim('1.500,25'), '1500.25');
    expect(SampleFormController.angkaKirim(' 120 '), '120');
    expect(SampleFormController.angkaKirim(''), '');
  });

  testWidgets('edit: semua data lama tampil di form', (tester) async {
    await _pasang(tester);
    expect(find.text('Edit Sample'), findsOneWidget);
    for (final t in ['88 BEKASI', 'JAWA BARAT', 'BEKASI', '120', 'SLIPPERS EVA', '1000', '1800.5', 'TERM 30', 'PT A', '1500.5',
        'PT B', '2000', 'Budi - Purchasing', '0812', 'catatan lama', 'Merah marun', 'Bordir logo hotel']) {
      await _lihat(tester, t);
    }
  });

  testWidgets('pilihan dari daftar tetap masuk walau snackbar masih tampil', (tester) async {
    await _pasang(tester);
    dialogWarning('Belum lengkap', 'Periksa isian yang ditandai merah.');
    await tester.pump(const Duration(milliseconds: 600));
    expect(Get.isSnackbarOpen, isTrue);

    await tester.tap(find.text('JAWA BARAT'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('JAWA TIMUR').last);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    final c = Get.find<SampleFormController>();
    expect(c.provinsi.value, 'JAWA TIMUR'); // dulu tetap JAWA BARAT (Get.back hanya menutup snackbar)
    expect(Get.isBottomSheetOpen, isFalse);
    await _tutupSnackbar(tester);
  });

  testWidgets('simpan: halaman tertutup walau snackbar masih tampil, harga desimal tidak berubah', (tester) async {
    final hasil = <bool?>[];
    final p = await _pasang(tester, hasil: hasil);
    dialogWarning('Belum lengkap', 'Periksa isian yang ditandai merah.');
    await tester.pump(const Duration(milliseconds: 600));
    expect(Get.isSnackbarOpen, isTrue);

    await tester.tap(find.text('Simpan perubahan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 800));
    expect(p.panggilUpdate, 1);
    expect(find.text('Simpan perubahan'), findsNothing); // form tertutup
    expect(hasil, [true]); // daftar / detail dimuat ulang
    final f = p.terkirim!;
    expect(_field(f, 'target_price'), '1800.5'); // dulu 18005
    expect(_field(f, 'kompetitor'), contains('"harga":"1500.5"')); // dulu 15005
    expect(_field(f, 'jawaban'), contains('Merah marun'));
    expect(_field(f, 'jawaban'), contains('Bordir logo hotel'));
    await _tutupSnackbar(tester);
  });

  testWidgets('data sample gagal dimuat: form kosong tidak tampil, coba lagi mengisi data', (tester) async {
    final p = _ProviderTiruan()..detailGagal = true;
    await _pasang(tester, p: p);
    expect(find.text('Data sample belum termuat'), findsOneWidget);
    expect(find.text('Simpan perubahan'), findsNothing);

    p.detailGagal = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Data sample belum termuat'), findsNothing);
    expect(find.text('Simpan perubahan'), findsOneWidget);
    await _lihat(tester, 'Budi - Purchasing');
  });

  testWidgets('pertanyaan gagal dimuat: simpan ditahan, muat ulang mengisi jawaban lama', (tester) async {
    final p = _ProviderTiruan()..pertanyaanGagal = true;
    await _pasang(tester, p: p);
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(p.panggilUpdate, 0); // dulu tersimpan dengan jawaban kosong -> spesifikasi lama terhapus
    expect(find.text('Spesifikasi belum termuat'), findsOneWidget);
    await _tutupSnackbar(tester);

    p.pertanyaanGagal = false;
    await _lihat(tester, 'Muat ulang');
    await tester.tap(find.text('Muat ulang'));
    await tester.pumpAndSettle();
    await _lihat(tester, 'Merah marun');
    await _lihat(tester, 'Bordir logo hotel');
  });

  // memastikan helper bersama tetap mengembalikan pilihan (dipakai modul lain juga)
  testWidgets('pilihDariDaftar: tutup tanpa memilih -> null', (tester) async {
    _abaikanPeringatanListTile();
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: SizedBox())));
    final f = pilihDariDaftar<String>(judul: 'Tes', data: ['A', 'B'], label: (e) => e);
    await tester.pumpAndSettle();
    dialogWarning('x', 'y');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byIcon(Icons.close_rounded).first);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(await f.timeout(const Duration(seconds: 1)), isNull);
    expect(Get.isBottomSheetOpen, isFalse);
    await _tutupSnackbar(tester);
  });
}
