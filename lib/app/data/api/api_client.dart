import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../components/custom_dialog.dart';
import '../../routes/app_pages.dart';
import '../../utils/constants.dart';
import '../../utils/string.dart';

/// VERSI 69: dasar semua provider API aplikasi Sales.
/// Setiap jawaban server diperiksa di satu tempat: bila token API sudah kedaluwarsa / tidak valid,
/// sesi di HP dihapus dan pengguna diarahkan ke halaman login (lihat [SesiBerakhir]).
/// Pemakaian: `class XxxProvider extends ApiClient` (sebelumnya `extends GetConnect`).
/// LoginProvider sengaja TIDAK memakai kelas ini (halaman login/splash tidak boleh memicu logout).
class ApiClient extends GetConnect {
  /// timeout sama dengan bawaan GetConnect (5 detik); provider boleh mengubahnya lewat super(timeout: ...)
  ApiClient({Duration timeout = const Duration(seconds: 5)})
      : super(timeout: timeout);

  bool _pemeriksaSesiTerpasang = false;

  @override
  GetHttpClient get httpClient {
    final c = super.httpClient;
    if (!_pemeriksaSesiTerpasang) {
      _pemeriksaSesiTerpasang = true;
      c.addResponseModifier((request, response) {
        SesiBerakhir.periksa(response);
        return response;
      });
    }
    return c;
  }
}

/// VERSI 69: logout otomatis saat token API ditolak server.
/// Server (middleware jwt.verify / App\Http\Middleware\JwtMiddleware) menjawab HTTP 200 dengan body
/// {"status": "Token is Expired"} / {"status": "Token is Invalid"} / {"status": "Authorization Token not found"}
/// (tanpa "success"). HTTP 401 juga dianggap sesi berakhir.
class SesiBerakhir {
  SesiBerakhir._();

  static const Set<String> _statusToken = {
    'token is expired',
    'token is invalid',
    'authorization token not found',
  };

  /// cegah logout / pesan ganda saat beberapa request ditolak bersamaan
  static bool _sedangLogout = false;

  static bool tokenBermasalah(Response r) {
    if (r.statusCode == 401) return true;
    final b = r.body;
    if (b is Map && b['success'] == null && b['status'] is String) {
      return _statusToken.contains(b['status'].toString().trim().toLowerCase());
    }
    return false;
  }

  static void periksa(Response r) {
    if (tokenBermasalah(r)) logoutOtomatis();
  }

  static bool get _masihLogin => storage.read('session') == true;

  static void logoutOtomatis() {
    if (_sedangLogout || !_masihLogin) return;
    _sedangLogout = true;
    if (kDebugMode) print('Token API kedaluwarsa / tidak valid -> logout otomatis');

    // sama dengan tombol Logout di halaman Akun (data akun lain tetap, seperti logout biasa),
    // ditambah token API lama dihapus. Token notifikasi (FCM) dibiarkan terdaftar supaya
    // notifikasi tetap masuk; bila HP dipakai login user lain, server memindahkannya.
    storage.remove('session');
    storage.remove(kToken);

    // beri jeda sebentar supaya halaman yang sedang menerima jawaban selesai memproses,
    // lalu semua halaman/dialog ditutup dan diarahkan ke login (sekali saja)
    Future.delayed(const Duration(milliseconds: 400), () {
      try {
        Get.closeAllSnackbars();
      } catch (_) {}
      Get.offAllNamed(Routes.LOGIN);
      Future.delayed(const Duration(milliseconds: 500), () {
        _sedangLogout = false;
        dialogWarning('Sesi Berakhir',
            'Sesi login Anda sudah habis. Silakan login kembali.');
      });
    });
  }
}
