import 'package:get/get.dart';

import '../controllers/quotation_approval_controller.dart';
import '../controllers/quotation_controller.dart';

/// VERSI 76
class QuotationBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<QuotationController>(() => QuotationController());
  }
}

/// VERSI 76
class QuotationApprovalBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<QuotationApprovalController>(() => QuotationApprovalController());
  }
}
