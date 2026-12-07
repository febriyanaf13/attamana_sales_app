import 'package:get/get.dart';

import '../../../data/api/api_client.dart';
import '../../../data/api/my_api.dart';
import '../../../utils/constants.dart';
import '../../../utils/string.dart';

/// VERSI 76: API Quotation aplikasi Sales (lihat docs/API_MOBILE_SALES.md bagian Quotation di web).
/// `role` = role yang dipilih saat login; server memeriksa role itu memang dimiliki user.
class QuotationProvider extends ApiClient {
  QuotationProvider() : super(timeout: const Duration(seconds: 60));

  /// pembuat provider; widget test mengganti ini dengan provider tiruan (tanpa server)
  static QuotationProvider Function() pabrik = () => QuotationProvider();

  static QuotationProvider baru() => pabrik();

  Map<String, String> get headers => {
        "Authorization": "Bearer ${storage.read(kToken)}",
        "Accept": "application/json"
      };

  String get userId => '${storage.read(kUserId)}';

  String get role => '${storage.read(kRoleName) ?? ''}';

  Map<String, String> get _dasar => {'userid': userId, 'role': role};

  Future<Response> getMaster() => get(Api.quotationMaster, headers: headers, query: _dasar);

  Future<Response> getCustomer(String cari) =>
      get(Api.quotationCustomer, headers: headers, query: {'cari': cari});

  Future<Response> getProduk(String cari) => get(Api.quotationProduk, headers: headers, query: {'cari': cari});

  Future<Response> getList(Map<String, String> query) =>
      get(Api.quotation, headers: headers, query: {...query, ..._dasar});

  Future<Response> getDetail(int id) => get('${Api.quotation}/$id', headers: headers, query: _dasar);

  /// [body] isian form; `items` berupa List<Map> (dikirim sebagai JSON)
  Future<Response> simpan(Map<String, dynamic> body) =>
      post(Api.quotationSimpan, {...body, ..._dasar}, headers: headers);

  Future<Response> getApproval(Map<String, String> query) =>
      get(Api.quotationApproval, headers: headers, query: {...query, ..._dasar});

  Future<Response> getJumlahApproval() => get(Api.quotationApprovalJumlah, headers: headers, query: _dasar);

  /// [status] APPROVE / NOT APPROVE; [data] list {quotation_id, valid_date_start, valid_date_end}
  Future<Response> putuskan(String status, String catatan, List<Map<String, dynamic>> data) => post(
      Api.quotationApproval,
      {'status': status, 'catatan': catatan, 'data': data, ..._dasar},
      headers: headers);
}
