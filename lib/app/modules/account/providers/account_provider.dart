import 'package:flutter/foundation.dart';
import 'package:get/get_connect/connect.dart';

import '../../../data/api/my_api.dart';
import '../../../utils/constants.dart';
import '../../../utils/string.dart';
import '../../../data/api/api_client.dart';

class AccountProvider extends ApiClient {
  var headers = {
    "Authorization": "Bearer ${storage.read(kToken)}",
    "Accept": "application/json"
  };

  Future<Response> postUpdatePassword(body) {
    var api = Api.updatePassword;
    if (kDebugMode) {
      print(api);
    }
    return post(api, body, headers: headers);
  }

  Future<Response> getIdFromListUser() {
    var api = Api.getUser;
    if (kDebugMode) {
      print(api);
    }
    return get(api, headers: headers);
  }
}
