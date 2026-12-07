import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../style/colors.dart';
import '../../sales_module/shared/sales_ui.dart';
import '../controllers/quotation_approval_controller.dart';
import '../models/quotation.dart';
import '../providers/quotation_provider.dart';

/// VERSI 76: lembar pilih available date (awal & akhir) untuk satu quotation. Hasil [mulai, akhir] (yyyy-MM-dd) atau null.
Future<List<String>?> pilihAvailableDate({
  required String judul,
  required String mulai,
  required String akhir,
  String? asliMulai,
  String? asliAkhir,
}) {
  return Get.bottomSheet<List<String>>(
    _AvailableDateSheet(judul: judul, mulai: mulai, akhir: akhir, asliMulai: asliMulai, asliAkhir: asliAkhir),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
  );
}

/// VERSI 76: lembar keputusan approval (APPROVE / NOT APPROVE) untuk satu atau banyak quotation.
/// [tanggal]: available date per quotation (id -> [mulai, akhir]) yang akan disimpan bila APPROVE.
/// Mengembalikan true bila minimal satu quotation berhasil diproses.
Future<bool> bukaKeputusanQuotation({
  required String status,
  required List<QuotationItem> items,
  required Map<int, List<String>> tanggal,
}) async {
  final hasil = await Get.bottomSheet<Map<String, dynamic>>(
    _KeputusanSheet(status: status, items: items, tanggal: tanggal),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    isDismissible: true,
  );
  if (hasil == null) return false;
  final berhasil = intDari(hasil['berhasil']);
  QuotationBadge.menunggu.value = intDari(hasil['menunggu']);
  await Get.bottomSheet(
    _HasilSheet(status: status, hasil: hasil),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
  );
  return berhasil > 0;
}

// ---------------------------------------------------------------------------------------------- umum

class _Lembar extends StatelessWidget {
  const _Lembar({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(maxHeight: Get.height * 0.9),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            Flexible(child: child),
          ],
        ),
      ),
    );
  }
}

String _tambahBulan(String ymdAwal, int bulan) {
  final d = DateTime.tryParse(ymdAwal) ?? DateTime.now();
  final target = DateTime(d.year, d.month + bulan, d.day);
  return ymd(target.subtract(const Duration(days: 1)));
}

// ---------------------------------------------------------------------------------------------- available date

class _AvailableDateSheet extends StatefulWidget {
  const _AvailableDateSheet({required this.judul, required this.mulai, required this.akhir, this.asliMulai, this.asliAkhir});

  final String judul;
  final String mulai;
  final String akhir;
  final String? asliMulai;
  final String? asliAkhir;

  @override
  State<_AvailableDateSheet> createState() => _AvailableDateSheetState();
}

class _AvailableDateSheetState extends State<_AvailableDateSheet> {
  late final cMulai = TextEditingController(text: widget.mulai);
  late final cAkhir = TextEditingController(text: widget.akhir);
  String? _error;

  void _simpan() {
    if (cMulai.text.isEmpty || cAkhir.text.isEmpty) {
      setState(() => _error = 'Tanggal awal dan akhir wajib diisi.');
      return;
    }
    if (cMulai.text.compareTo(cAkhir.text) > 0) {
      setState(() => _error = 'Tanggal akhir tidak boleh sebelum tanggal awal.');
      return;
    }
    Navigator.of(context).pop([cMulai.text, cAkhir.text]);
  }

  @override
  Widget build(BuildContext context) {
    return _Lembar(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.judul, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kSlate900)),
            const SizedBox(height: 4),
            const Text('Masa berlaku harga quotation. Disimpan saat quotation di-approve.',
                style: TextStyle(fontSize: 12, color: kSlate500)),
            const SizedBox(height: 16),
            RentangTanggalField(
              cMulai: cMulai,
              cAkhir: cAkhir,
              onChanged: () => setState(() => _error = null),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: const TextStyle(color: kMerah, fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            const SizedBox(height: 18),
            Row(
              children: [
                if (widget.asliMulai != null && widget.asliMulai!.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => setState(() {
                      cMulai.text = widget.asliMulai!;
                      cAkhir.text = widget.asliAkhir ?? widget.asliMulai!;
                      _error = null;
                    }),
                    icon: const Icon(Icons.restart_alt_rounded, size: 18),
                    label: const Text('Seperti diajukan'),
                    style: TextButton.styleFrom(foregroundColor: kSlate500),
                  ),
                const Spacer(),
                ElevatedButton(
                  onPressed: _simpan,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Pakai tanggal ini', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// VERSI 76: dua tanggal (awal & akhir) + pintasan masa berlaku dari tanggal awal (dipakai form & approval)
class RentangTanggalField extends StatefulWidget {
  const RentangTanggalField({super.key, required this.cMulai, required this.cAkhir, this.onChanged});

  final TextEditingController cMulai;
  final TextEditingController cAkhir;
  final VoidCallback? onChanged;

  @override
  State<RentangTanggalField> createState() => RentangTanggalFieldState();
}

class RentangTanggalFieldState extends State<RentangTanggalField> {
  int _versi = 0; // paksa SalesDateField membaca ulang controller setelah pintasan

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
                child: SalesDateField(
                    key: ValueKey('m$_versi'),
                    label: 'Mulai',
                    controller: widget.cMulai,
                    wajib: true,
                    onChanged: widget.onChanged)),
            const Padding(
              padding: EdgeInsets.fromLTRB(8, 26, 8, 0),
              child: Icon(Icons.arrow_forward_rounded, size: 18, color: kSlate500),
            ),
            Expanded(
                child: SalesDateField(
                    key: ValueKey('a$_versi'),
                    label: 'Sampai',
                    controller: widget.cAkhir,
                    wajib: true,
                    onChanged: widget.onChanged)),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final p in const [
              [1, '1 bulan'],
              [3, '3 bulan'],
              [6, '6 bulan'],
              [12, '1 tahun'],
            ])
              ActionChip(
                label: Text(p[1] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                avatar: const Icon(Icons.bolt_rounded, size: 15, color: kPrimaryColor),
                backgroundColor: kSlate50,
                side: const BorderSide(color: Color(0xFFE2E8F0)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                onPressed: () {
                  if (widget.cMulai.text.isEmpty) widget.cMulai.text = ymd(DateTime.now());
                  setState(() {
                    widget.cAkhir.text = _tambahBulan(widget.cMulai.text, p[0] as int);
                    _versi++;
                  });
                  widget.onChanged?.call();
                },
              ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------------------------- keputusan

class _KeputusanSheet extends StatefulWidget {
  const _KeputusanSheet({required this.status, required this.items, required this.tanggal});

  final String status;
  final List<QuotationItem> items;
  final Map<int, List<String>> tanggal;

  @override
  State<_KeputusanSheet> createState() => _KeputusanSheetState();
}

class _KeputusanSheetState extends State<_KeputusanSheet> {
  final cCatatan = TextEditingController();
  final cMulai = TextEditingController();
  final cAkhir = TextEditingController();
  bool samakan = false;
  bool proses = false;
  String? error;

  bool get approve => widget.status == 'APPROVE';
  Color get warna => approve ? kHijau : kMerah;
  bool get banyak => widget.items.length > 1;

  static const _cepatApprove = ['Harga sesuai', 'Disetujui', 'Lanjutkan ke SO'];
  static const _cepatTolak = ['Harga di bawah standar', 'Revisi harga', 'Data belum lengkap'];

  @override
  void initState() {
    super.initState();
    final pertama = widget.items.first;
    final t = widget.tanggal[pertama.id];
    cMulai.text = t != null ? t[0] : pertama.mulai;
    cAkhir.text = t != null ? t[1] : pertama.akhir;
  }

  @override
  void dispose() {
    cCatatan.dispose();
    cMulai.dispose();
    cAkhir.dispose();
    super.dispose();
  }

  Future<void> _kirim() async {
    final catatan = cCatatan.text.trim();
    if (catatan.isEmpty) {
      setState(() => error = 'Notes wajib diisi.');
      return;
    }
    final pakaiForm = approve && (!banyak || samakan);
    if (pakaiForm) {
      if (cMulai.text.isEmpty || cAkhir.text.isEmpty) {
        setState(() => error = 'Available date wajib diisi.');
        return;
      }
      if (cMulai.text.compareTo(cAkhir.text) > 0) {
        setState(() => error = 'Available date akhir tidak boleh sebelum tanggal awal.');
        return;
      }
    }
    final data = widget.items.map((q) {
      final t = widget.tanggal[q.id] ?? [q.mulai, q.akhir];
      return {
        'quotation_id': q.id,
        'valid_date_start': pakaiForm ? cMulai.text : t[0],
        'valid_date_end': pakaiForm ? cAkhir.text : t[1],
      };
    }).toList();

    setState(() {
      proses = true;
      error = null;
    });
    final r = await QuotationProvider.baru().putuskan(widget.status, catatan, data);
    if (!mounted) return;
    setState(() => proses = false);
    final body = r.body;
    if (r.status.isOk && body is Map && body['data'] is List) {
      Navigator.of(context).pop(Map<String, dynamic>.from(body));
    } else if (r.status.connectionError) {
      setState(() => error = 'Tidak ada koneksi internet. Coba lagi.');
    } else {
      setState(() => error = body is Map ? '${body['message'] ?? body['status'] ?? 'Gagal diproses'}' : 'Gagal diproses');
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.items.length;
    final total = widget.items.fold(0.0, (a, e) => a + e.total);
    final cepat = approve ? _cepatApprove : _cepatTolak;
    return _Lembar(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: warna.withOpacity(0.12), borderRadius: BorderRadius.circular(14)),
                  child: Icon(approve ? Icons.verified_rounded : Icons.cancel_rounded, color: warna, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(approve ? 'Approve $n quotation' : 'Not approve $n quotation',
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: kSlate900)),
                      const SizedBox(height: 2),
                      Text('Nilai ${fmtRupiah(total)}',
                          style: const TextStyle(fontSize: 12.5, color: kSlate500, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(color: kSlate50, borderRadius: BorderRadius.circular(14)),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Column(
                children: [
                  for (final q in widget.items.take(4))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(q.nomor,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: kSlate500)),
                                Text(q.customer.isEmpty ? '-' : q.customer,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kSlate900)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(fmtRupiahRingkas(q.total),
                              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: kSlate700)),
                        ],
                      ),
                    ),
                  if (n > 4)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text('dan ${n - 4} quotation lainnya',
                          style: const TextStyle(fontSize: 12, color: kSlate500, fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
            ),
            if (approve) ...[
              const SizedBox(height: 18),
              const Row(
                children: [
                  Icon(Icons.event_available_rounded, size: 18, color: kPrimaryColor),
                  SizedBox(width: 8),
                  Text('Available date', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: kSlate900)),
                ],
              ),
              const SizedBox(height: 4),
              const Text('Tanggal berlaku harga yang disimpan saat quotation di-approve (sama dengan di web).',
                  style: TextStyle(fontSize: 11.5, color: kSlate500)),
              const SizedBox(height: 10),
              if (banyak)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: kSlate100, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      _Segmen(
                          teks: 'Masing-masing',
                          aktif: !samakan,
                          onTap: () => setState(() {
                                samakan = false;
                                error = null;
                              })),
                      _Segmen(
                          teks: 'Samakan semua',
                          aktif: samakan,
                          onTap: () => setState(() {
                                samakan = true;
                                error = null;
                              })),
                    ],
                  ),
                ),
              if (banyak && !samakan)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    children: [
                      for (final q in widget.items.take(6))
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              Expanded(
                                  child: Text(q.nomor,
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kSlate700))),
                              Text(() {
                                final t = widget.tanggal[q.id] ?? [q.mulai, q.akhir];
                                return '${fmtTanggal(t[0])} - ${fmtTanggal(t[1])}';
                              }(), style: const TextStyle(fontSize: 12, color: kSlate500, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      if (n > 6)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text('+${n - 6} lainnya memakai tanggal masing-masing',
                              style: const TextStyle(fontSize: 11.5, color: kSlate500)),
                        ),
                    ],
                  ),
                ),
              if (!banyak || samakan)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: RentangTanggalField(cMulai: cMulai, cAkhir: cAkhir, onChanged: () => setState(() => error = null)),
                ),
            ],
            const SizedBox(height: 18),
            SalesTextField(
              label: 'Notes',
              controller: cCatatan,
              wajib: true,
              maxLines: 3,
              hint: approve ? 'Catatan approval' : 'Alasan tidak di-approve',
              onChanged: (_) {
                if (error != null) setState(() => error = null);
              },
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: cepat
                  .map((t) => ActionChip(
                        label: Text(t, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFE2E8F0)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        onPressed: () => setState(() {
                          cCatatan.text = t;
                          error = null;
                        }),
                      ))
                  .toList(),
            ),
            if (error != null)
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: kMerah.withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: kMerah, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(error!,
                            style: const TextStyle(color: kMerah, fontSize: 12.5, fontWeight: FontWeight.w600))),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: proses ? null : _kirim,
                style: ElevatedButton.styleFrom(
                  backgroundColor: warna,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: warna.withOpacity(0.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: proses
                    ? const SizedBox(
                        width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                    : Icon(approve ? Icons.check_rounded : Icons.close_rounded),
                label: Text(
                    proses ? 'Memproses...' : (approve ? 'Approve $n quotation' : 'Not approve $n quotation'),
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Segmen extends StatelessWidget {
  const _Segmen({required this.teks, required this.aktif, required this.onTap});

  final String teks;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: aktif ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: aktif ? [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 6, offset: const Offset(0, 2))] : null,
          ),
          alignment: Alignment.center,
          child: Text(teks,
              style: TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w800, color: aktif ? kPrimaryColor : kSlate500)),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------- hasil

class _HasilSheet extends StatelessWidget {
  const _HasilSheet({required this.status, required this.hasil});

  final String status;
  final Map<String, dynamic> hasil;

  @override
  Widget build(BuildContext context) {
    final data = (hasil['data'] is List ? hasil['data'] as List : []).map((e) => Map<String, dynamic>.from(e)).toList();
    final berhasil = intDari(hasil['berhasil']);
    final gagal = intDari(hasil['gagal']);
    final semuaOk = gagal == 0 && berhasil > 0;
    final w = semuaOk ? (status == 'APPROVE' ? kHijau : kMerah) : (berhasil > 0 ? kOranye : kMerah);
    return _Lembar(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(color: w.withOpacity(0.12), shape: BoxShape.circle),
              child: Icon(
                  semuaOk ? (status == 'APPROVE' ? Icons.task_alt_rounded : Icons.do_not_disturb_on_rounded) : Icons.info_rounded,
                  color: w,
                  size: 34),
            ),
            const SizedBox(height: 12),
            Text(teksDari(hasil['message']),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: kSlate900)),
            if (status == 'APPROVE' && berhasil > 0)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('Available date sudah diperbarui sesuai tanggal approval.',
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: kSlate500)),
              ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: data
                    .map((d) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(boolDari(d['ok']) ? Icons.check_circle_rounded : Icons.error_rounded,
                              color: boolDari(d['ok']) ? kHijau : kMerah),
                          title: Text(teksDari(d['quotation_number']).isEmpty ? '#${d['quotation_id']}' : teksDari(d['quotation_number']),
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                          subtitle: Text(teksDari(d['pesan']), style: const TextStyle(fontSize: 12)),
                        ))
                    .toList(),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: kSlate900,
                  side: const BorderSide(color: Color(0xFFE2E8F0)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Selesai', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

