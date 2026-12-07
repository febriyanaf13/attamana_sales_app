import 'package:get/get.dart';

import '../../../data/api/api_client.dart';
import '../../../data/api/my_api.dart';
import '../../../utils/constants.dart';
import '../../../utils/string.dart';

/// VERSI 78: API approval jadwal kunjungan (activity) untuk role SALES MANAGER & SALES SUPPORT.
/// Server: app/Http/Controllers/API/ApprovalKunjunganController.php
class ApprovalKunjunganProvider extends ApiClient {
  ApprovalKunjunganProvider() : super(timeout: const Duration(seconds: 30));

  Map<String, String> get headers => {
        "Authorization": "Bearer ${storage.read(kToken)}",
        "Accept": "application/json"
      };

  Map<String, String> get _dasar => {
        'userid': '${storage.read(kUserId)}',
        'role': '${storage.read(kRoleName) ?? ''}',
      };

  /// status: MENUNGGU (jadwal + perubahan lokasi) | RIWAYAT (30 hari terakhir)
  Future<Response> getDaftar(String status) =>
      get(Api.approvalKunjungan, headers: headers, query: {..._dasar, 'status': status});

  /// {jadwal, lokasi, total} untuk badge menu
  Future<Response> getJumlah() => get(Api.approvalKunjunganJumlah, headers: headers, query: _dasar);

  /// status APPROVE | REJECT; alasan wajib saat REJECT
  Future<Response> putuskan(List<int> ids, String status, String alasan) => post(
      Api.approvalKunjunganPutuskan,
      FormData({..._dasar, 'kunjungan_id': ids.join(','), 'status': status, 'alasan_tolak': alasan}),
      headers: headers);

  /// perubahan lokasi bertemu; catatan wajib saat REJECT
  Future<Response> putuskanLokasi(List<int> ids, String status, String catatan) => post(
      Api.approvalKunjunganLokasi,
      FormData({..._dasar, 'kunjungan_id': ids.join(','), 'status': status, 'catatan': catatan}),
      headers: headers);
}
