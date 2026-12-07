import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../../data/api/my_api.dart';
import '../../../../utils/constants.dart';
import '../../../../utils/string.dart';
import '../../../../data/api/api_client.dart';

class ActivityProvider extends ApiClient {
  /// VERSI 80.2: batas waktu 30 detik (bawaan ApiClient 5 detik). Simpan activity bisa lebih lama dari 5 detik
  /// (geocode alamat customer, cek bentrok jadwal), sehingga dulu sering terputus dan muncul "Koneksi Gagal".
  /// Sama dengan provider lain (Sales Order, Notifikasi, Approval Kunjungan 30 detik; Quotation, Sample 60 detik).
  ActivityProvider() : super(timeout: const Duration(seconds: 30));

  var headers = {
    "Authorization": "Bearer ${storage.read(kToken)}",
    "Accept": "application/json"
  };

  Future<Response> postReqListVisit(body) {
    var api = Api.listActivity;
    if (kDebugMode) {
      print(api);
    }
    return post(api, body, headers: headers);
  }

  Future<Response> getDetailVisit(visitId) {
    // VERSI 53: userid -> server menghitung hak ubah lokasi bertemu
    var api = '${Api.detailActivity}/$visitId?userid=${storage.read(kUserId)}';
    if (kDebugMode) {
      print(api);
    }
    return get(api, headers: headers);
  }

  Future<Response> getExistingCustomer() {
    var api = Api.existingCustomer;
    if (kDebugMode) {
      print(api);
    }
    return get(api, headers: headers);
  }

  Future<Response> getJenisKunjungan() {
    var api = Api.jenisKunjungan;
    if (kDebugMode) {
      print(api);
    }
    return get(api, headers: headers);
  }

  Future<Response> postSimpanActivity(body) {
    var api = Api.simpanActivity;
    if (kDebugMode) {
      print(api);
    }
    return post(api, body, headers: headers);
  }

  Future<Response> updateActivity(body) {
    var api = Api.updateActivity;
    if (kDebugMode) {
      print(api);
    }
    return post(api, body, headers: headers);
  }

  Future<Response> postPresensiActivity(body) {
    var api = Api.presensiActivity;
    if (kDebugMode) {
      print(api);
    }
    return post(api, body, headers: headers);
  }

  Future<Response> postKunjunganAutoCheckOutActivity(body) {
    var api = Api.kunjunganAutoCheckOutActivity;
    if (kDebugMode) {
      print(api);
    }
    return post(api, body, headers: headers);
  }

  Future<Response> getLead(int userId) {
    var api = '${Api.lead}/$userId';
    if (kDebugMode) {
      print(api);
    }
    return get(api, headers: headers);
  }

  Future<Response> postImageCheckIn(body) {
    var api = Api.uploadCheckinImage;
    if (kDebugMode) {
      print(api);
    }
    return post(api, body, headers: headers);
  }

  /// VERSI 53: ubah lokasi bertemu (userid, kunjungan_id, lokasi, latitude, longitude, alasan)
  Future<Response> postUbahLokasi(body) {
    var api = Api.ubahLokasiActivity;
    if (kDebugMode) {
      print(api);
    }
    return post(api, body, headers: headers);
  }

  /// VERSI 53: daftar pegawai yang bisa dipilih sebagai pendamping
  Future<Response> getListPendamping() {
    var api = '${Api.listPendamping}?userid=${storage.read(kUserId)}';
    if (kDebugMode) {
      print(api);
    }
    return get(api, headers: headers);
  }
}
