import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

// VERSI 78: approval jadwal kunjungan
import '../modules/approval_kunjungan/views/approval_kunjungan_menu.dart';
import '../modules/approval_kunjungan/views/approval_kunjungan_view.dart';
import '../modules/notification/controllers/notification_controller.dart';
import '../modules/notification/providers/notifikasi_provider.dart';
// VERSI 84: detail notifikasi SOP CS
import '../modules/notification/views/notifikasi_detail_view.dart';
import '../modules/pendampingan/views/pendampingan_view.dart';
// VERSI 76: quotation
import '../modules/quotation/controllers/quotation_approval_controller.dart';
import '../modules/quotation/views/quotation_detail_view.dart';
import '../modules/sales_module/sales_order/views/so_tracking_detail_view.dart';
import '../modules/sample_and_pricing/views/sample_detail_view.dart';
import '../routes/app_pages.dart';
import '../utils/constants.dart';
import '../utils/string.dart';

const _kChannelId = 'attamana_notif';
const _kChannelNama = 'Notifikasi Attamana';
const _kTokenFcm = 'fcm_token';

/// Pesan yang datang saat aplikasi tertutup / di latar belakang. Notifikasi ditampilkan otomatis oleh sistem
/// (payload `notification` dari server), jadi di sini tidak perlu apa-apa.
@pragma('vm:entry-point')
Future<void> notifikasiLatarBelakang(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

/// VERSI 51: push notification (Firebase Cloud Messaging) aplikasi sales.
///
/// - token HP didaftarkan ke server setelah login (StaffHome) dan saat token berganti, dihapus saat logout
/// - notifikasi yang datang saat aplikasi dibuka ditampilkan lewat flutter_local_notifications
/// - notifikasi yang diketuk membuka halaman terkait (tracking SO, request pendampingan, activity, sample)
/// - jumlah belum dibaca untuk badge lonceng di beranda
///
/// Bila Firebase belum dikonfigurasi (google-services.json belum ada), aplikasi tetap jalan tanpa push;
/// daftar notifikasi tetap bisa dibuka dari lonceng.
class NotifikasiService extends GetxService {
  static NotifikasiService get to => Get.find<NotifikasiService>();

  final aktif = false.obs;
  final jumlahBelum = 0.obs;
  final pendampinganMenunggu = 0.obs;

  final _lokal = FlutterLocalNotificationsPlugin();
  Map<String, dynamic>? _tujuanTertunda;

  static Future<void> pasang() async {
    final s = Get.put(NotifikasiService(), permanent: true);
    await s._init();
  }

  Future<void> _init() async {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(notifikasiLatarBelakang);
      aktif.value = true;
    } catch (e) {
      if (kDebugMode) print('Firebase belum dikonfigurasi: $e');
      return;
    }

    try {
      await _lokal.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/launcher_icon'),
          iOS: DarwinInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: (r) {
          if (r.payload == null || r.payload!.isEmpty) return;
          try {
            bukaDariData(Map<String, dynamic>.from(jsonDecode(r.payload!)));
          } catch (_) {}
        },
      );
      await _lokal
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(const AndroidNotificationChannel(
            _kChannelId,
            _kChannelNama,
            description:
                'Status sales order, pendampingan activity, sample & pengingat',
            importance: Importance.high,
          ));

      // aplikasi sedang dibuka -> tampilkan sendiri & perbarui badge
      FirebaseMessaging.onMessage.listen((m) {
        final n = m.notification;
        if (n != null) {
          _lokal.show(
            m.hashCode,
            n.title,
            n.body,
            NotificationDetails(
              android: AndroidNotificationDetails(_kChannelId, _kChannelNama,
                  importance: Importance.high,
                  priority: Priority.high,
                  styleInformation: BigTextStyleInformation(n.body ?? '')),
              iOS: const DarwinNotificationDetails(),
            ),
            payload: jsonEncode(m.data),
          );
        }
        muatJumlah();
        // VERSI 76: quotation baru -> perbarui badge Approval Quotation
        if ('${m.data['ref_tabel'] ?? ''}' == 'quotations') QuotationBadge.muat();
        // VERSI 78: jadwal / lokasi activity perlu approval -> perbarui badge Approval Kunjungan
        if (_perluApprovalKunjungan('${m.data['ref_tabel'] ?? ''}', '${m.data['tipe'] ?? ''}')) {
          ApprovalKunjunganBadge.muat();
        }
      });

      // diketuk saat aplikasi di latar belakang
      FirebaseMessaging.onMessageOpenedApp.listen((m) => bukaDariData(m.data));

      // diketuk saat aplikasi tertutup -> dibuka setelah beranda siap
      final awal = await FirebaseMessaging.instance.getInitialMessage();
      if (awal != null) _tujuanTertunda = Map<String, dynamic>.from(awal.data);

      // VERSI 82: notifikasi lokal (ditampilkan saat aplikasi terbuka) yang baru diketuk setelah aplikasi ditutup
      if (_tujuanTertunda == null) {
        final luncur = await _lokal.getNotificationAppLaunchDetails();
        final payload = luncur?.notificationResponse?.payload;
        if ((luncur?.didNotificationLaunchApp ?? false) && payload != null && payload.isNotEmpty) {
          try {
            _tujuanTertunda = Map<String, dynamic>.from(jsonDecode(payload));
          } catch (_) {
            _tujuanTertunda = <String, dynamic>{};
          }
        }
      }

      FirebaseMessaging.instance.onTokenRefresh.listen((t) => _kirimToken(t));
    } catch (e) {
      if (kDebugMode) print('Inisialisasi notifikasi gagal: $e');
    }
  }

  bool get _login =>
      storage.read('session') == true && storage.read(kUserId) != null;

  /// dipanggil setelah login / saat beranda dibuka
  Future<void> daftarkanToken() async {
    if (!aktif.value || !_login) return;
    try {
      final izin = await FirebaseMessaging.instance
          .requestPermission(alert: true, badge: true, sound: true);
      if (izin.authorizationStatus == AuthorizationStatus.denied) return;
      final t = await FirebaseMessaging.instance.getToken();
      if (t != null && t.isNotEmpty) await _kirimToken(t);
      debugPrint('🔥 FCM TOKEN: $t');
    } catch (e) {
      if (kDebugMode) print('Token FCM gagal: $e');
    }
  }

  Future<void> _kirimToken(String token) async {
    if (!_login) return;
    try {
      final info = await PackageInfo.fromPlatform();
      final r = await NotifikasiProvider().simpanPerangkat(
          token, Platform.isIOS ? 'ios' : 'android', info.version);
      if (r.status.isOk && r.body is Map && r.body['success'] == true) {
        storage.write(_kTokenFcm, token);
      }
    } catch (_) {}
  }

  /// dipanggil SEBELUM data login dihapus (logout): HP berhenti menerima notifikasi user ini
  Future<void> hapusToken() async {
    final t = storage.read(_kTokenFcm);
    if (t == null) return;
    try {
      await NotifikasiProvider().hapusPerangkat('$t');
    } catch (_) {}
    storage.remove(_kTokenFcm);
    jumlahBelum.value = 0;
    pendampinganMenunggu.value = 0;
  }

  Future<void> muatJumlah() async {
    if (!_login) return;
    try {
      final r = await NotifikasiProvider().getJumlah();
      if (r.status.isOk && r.body is Map && r.body['success'] == true) {
        jumlahBelum.value = int.tryParse('${r.body['belum_dibaca']}') ?? 0;
        pendampinganMenunggu.value =
            int.tryParse('${r.body['pendampingan_menunggu']}') ?? 0;
      }
    } catch (_) {}
  }

  /// dipanggil beranda setelah tampil: buka notifikasi yang diketuk saat aplikasi masih tertutup
  void prosesTertunda() {
    final d = _tujuanTertunda;
    _tujuanTertunda = null;
    if (d != null)
      Future.delayed(const Duration(milliseconds: 400), () => bukaDariData(d));
  }

  /// data push FCM: notif_id, tipe, ref_tabel, ref_id, url
  ///
  /// VERSI 82: notifikasi HP yang diketuk (aplikasi terbuka, di latar belakang, maupun tertutup) selalu membuka
  /// menu Notifikasi. Notifikasi itu ditandai dibaca; halaman detail dibuka dari daftar (NotificationController.buka).
  void bukaDariData(Map<String, dynamic> d) {
    if (!_login) return;
    // aplikasi masih di splash / login (mis. baru dibuka dari latar belakang): tunggu beranda siap
    final rute = Get.currentRoute;
    if (rute.isEmpty || rute == Routes.SPLASH || rute == Routes.LOGIN) {
      _tujuanTertunda = d;
      return;
    }
    _tandaiDibaca(int.tryParse('${d['notif_id'] ?? ''}') ?? 0);
    if (rute == Routes.NOTIFICATION) return;
    Get.toNamed(Routes.NOTIFICATION);
  }

  /// VERSI 82: tandai notifikasi yang diketuk sebagai dibaca, lalu perbarui badge & daftar yang sedang terbuka
  Future<void> _tandaiDibaca(int id) async {
    if (id > 0) {
      try {
        await NotifikasiProvider().baca(ids: [id]);
      } catch (_) {}
    }
    muatJumlah();
    if (Get.isRegistered<NotificationController>()) {
      Get.find<NotificationController>().muatUlang();
    }
  }

  /// VERSI 78: notifikasi activity yang dibuka di halaman Approval Kunjungan (sama dengan API NotifikasiMobileController::tujuan)
  bool _perluApprovalKunjungan(String refTabel, String tipe) =>
      refTabel == 'kunjungans' && (tipe == 'ACTIVITY_APPROVAL' || tipe == 'LOKASI_ACTIVITY');

  /// tujuan dari API daftar notifikasi (field `buka`)
  void bukaHalaman(String halaman, int id) {
    switch (halaman) {
      case 'SO_TRACKING':
        Get.to(() => SoTrackingDetailView(pesananId: id));
        break;
      case 'PENDAMPINGAN':
        Get.to(() => const PendampinganView());
        break;
      case 'APPROVAL_KUNJUNGAN': // VERSI 78
        Get.to(() => const ApprovalKunjunganView());
        break;
      case 'ACTIVITY':
        Get.toNamed(Routes.ACTIVITY);
        break;
      case 'SAMPLE':
        Get.to(() => SampleDetailView(sampleId: id));
        break;
      // VERSI 76
      case 'QUOTATION_APPROVAL':
        Get.toNamed(Routes.QUOTATION_APPROVAL);
        break;
      case 'QUOTATION':
        Get.to(() => QuotationDetailView(quotationId: id));
        break;
      // VERSI 84: komplain, discrepancy, info pelanggan, review akun, pengumuman -> halaman detail (hanya baca)
      case 'KOMPLAIN':
      case 'DISCREPANCY':
      case 'PELANGGAN':
      case 'REVIEW_AKUN':
      case 'PENGUMUMAN':
        if (id > 0) Get.to(() => NotifikasiDetailView(halaman: halaman, id: id));
        break;
      case 'LEAD':
        Get.toNamed(Routes.LEAD);
        break;
      // VERSI 84: hasil approval HR -> menu HR yang sudah ada
      case 'CUTI':
        Get.toNamed(Routes.CUTI);
        break;
      case 'LEMBUR':
        Get.toNamed(Routes.LEMBUR);
        break;
      case 'KASBON':
        Get.toNamed(Routes.KASBON);
        break;
      case 'SLIP_GAJI':
        Get.toNamed(Routes.SLIP_GAJI);
        break;
      default:
        break;
    }
  }
}
