import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../sales_module/shared/sales_ui.dart';
import '../providers/approval_kunjungan_provider.dart';

/// VERSI 78: angka badge menu "Approval Kunjungan" (beranda SALES MANAGER & SALES SUPPORT):
/// jadwal + perubahan lokasi yang menunggu keputusan (sama dengan badge menu Activity Approval di web, v71).
/// Dimuat saat menu tampil, diperbarui oleh halaman approval setiap kali datanya dimuat ulang,
/// dan saat notifikasi activity yang perlu approval masuk (notifikasi_service.dart).
class ApprovalKunjunganBadge {
  ApprovalKunjunganBadge._();

  static final menunggu = 0.obs;

  static Future<void> muat() async {
    try {
      final r = await ApprovalKunjunganProvider().getJumlah();
      if (r.status.isOk && r.body is Map && r.body['success'] == true) {
        menunggu.value = intDari(r.body['total']);
      }
    } catch (_) {
      // badge hanya pelengkap; gagal dimuat tidak mengganggu beranda
    }
  }
}

/// VERSI 78: pembungkus tile menu (CustomMenuHome) dengan badge angka di pojok kanan atas,
/// tampilan sama dengan badge Approval Quotation (v76).
class ApprovalKunjunganMenuBadge extends StatefulWidget {
  const ApprovalKunjunganMenuBadge({super.key, required this.child});

  final Widget child;

  @override
  State<ApprovalKunjunganMenuBadge> createState() => _ApprovalKunjunganMenuBadgeState();
}

class _ApprovalKunjunganMenuBadgeState extends State<ApprovalKunjunganMenuBadge> {
  @override
  void initState() {
    super.initState();
    ApprovalKunjunganBadge.muat();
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
            final n = ApprovalKunjunganBadge.menunggu.value;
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
