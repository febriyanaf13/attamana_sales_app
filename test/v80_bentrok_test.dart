import 'package:attamana_salles_app/app/modules/sales_module/activity/controllers/activity_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// VERSI 80: dialog bentrok jadwal activity (jawaban server bentrok=SAMA / DEKAT)
void main() {
  Future<ActivityController> siapkan(WidgetTester tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: Text('form'))));
    return ActivityController(); // tanpa Get.put -> onInit (panggilan API) tidak dijalankan
  }

  testWidgets('DEKAT: Ya, Simpan mengirim ulang', (tester) async {
    final c = await siapkan(tester);
    var kirimUlang = 0;
    final ditangani = c.tanganiBentrok({
      'success': false, 'bentrok': 'DEKAT', 'perlu_konfirmasi': true,
      'message': 'Jadwal ini hanya berjarak 15 menit dari jadwal lain pada 12-12-2026 pukul 07:00. Tetap proses?',
    }, () => kirimUlang++);
    await tester.pumpAndSettle();
    expect(ditangani, isTrue);
    expect(find.text('Jadwal Berdekatan'), findsOneWidget);
    expect(find.text('Ganti Jam'), findsOneWidget);
    await tester.tap(find.text('Ya, Simpan'));
    await tester.pumpAndSettle();
    expect(kirimUlang, 1);
  });

  testWidgets('DEKAT: Ganti Jam tidak mengirim', (tester) async {
    final c = await siapkan(tester);
    var kirimUlang = 0;
    c.tanganiBentrok({'bentrok': 'DEKAT', 'message': 'x'}, () => kirimUlang++);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ganti Jam'));
    await tester.pumpAndSettle();
    expect(kirimUlang, 0);
    expect(find.text('Jadwal Berdekatan'), findsNothing);
  });

  testWidgets('SAMA: ditolak, hanya tombol Ganti Jam', (tester) async {
    final c = await siapkan(tester);
    var kirimUlang = 0;
    c.tanganiBentrok({'bentrok': 'SAMA', 'message': 'Sudah ada jadwal pada 12-12-2026 pukul 07:00. Silakan ganti jam activity.'},
        () => kirimUlang++);
    await tester.pumpAndSettle();
    expect(find.text('Jadwal Sudah Ada'), findsOneWidget);
    expect(find.text('Ya, Simpan'), findsNothing);
    await tester.tap(find.text('Ganti Jam'));
    await tester.pumpAndSettle();
    expect(kirimUlang, 0);
  });

  testWidgets('jawaban biasa tidak ditangani', (tester) async {
    final c = await siapkan(tester);
    expect(c.tanganiBentrok({'success': false, 'message': 'Customer tidak ditemukan'}, () {}), isFalse);
  });
}
