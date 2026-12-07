import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../sales_module/shared/sales_ui.dart';
import '../controllers/quotation_approval_controller.dart';

/// VERSI 76: angka quotation menunggu approval di pojok menu "Approval Quotation" (beranda).
/// Jumlah dimuat saat menu tampil, diperbarui setelah approval dan saat notifikasi quotation masuk.
class QuotationMenuBadge extends StatefulWidget {
  const QuotationMenuBadge({super.key, required this.child});

  final Widget child;

  @override
  State<QuotationMenuBadge> createState() => _QuotationMenuBadgeState();
}

class _QuotationMenuBadgeState extends State<QuotationMenuBadge> {
  @override
  void initState() {
    super.initState();
    QuotationBadge.muat();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: widget.child),
        Positioned(
          top: 4,
          right: 6,
          child: Obx(() {
            final n = QuotationBadge.menunggu.value;
            if (n <= 0) return const SizedBox.shrink();
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              constraints: const BoxConstraints(minWidth: 20),
              decoration: BoxDecoration(
                color: kOranye,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Text(n > 99 ? '99+' : '$n',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
            );
          }),
        ),
      ],
    );
  }
}
