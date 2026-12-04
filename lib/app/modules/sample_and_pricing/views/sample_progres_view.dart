// VERSI 67: progres detail sample untuk sales pemilik sample (hanya baca, sama dengan halaman web Progres Sample).
//
// Isi: ringkasan progres keseluruhan + stepper langkah, lalu kartu per langkah yang bisa dibuka:
// status, progres (desimal dari bobot sub: Done 100%, Progress 50%), pelaksana / pengawas, tanggal, catatan,
// sub-tahapan + statusnya, hasil Pricing, Product & BOM, lampiran (gambar / PDF, bisa dipratinjau) dan riwayat.
// Data dari API GET sample/{id}/progres.

import 'package:flutter/material.dart';

import '../../../style/colors.dart';
import '../../sales_module/shared/sales_ui.dart';
import '../models/sample.dart';
import '../providers/sample_provider.dart';
import 'lampiran_preview_view.dart';

/// Buka halaman progres; [fokusTaskId] = langkah yang langsung dibuka (dari detail sample).
Future<void> bukaProgresSample(BuildContext context, {required int sampleId, String kode = '', int? fokusTaskId}) {
  return Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => SampleProgresView(sampleId: sampleId, kode: kode, fokusTaskId: fokusTaskId),
  ));
}

class SampleProgresView extends StatefulWidget {
  const SampleProgresView({super.key, required this.sampleId, this.kode = '', this.fokusTaskId, this.provider});

  final int sampleId;
  final String kode;
  final int? fokusTaskId;
  final SampleProvider? provider; // untuk widget test (provider tiruan), sama dengan pola sample_aksi_view

  @override
  State<SampleProgresView> createState() => _SampleProgresViewState();
}

class _SampleProgresViewState extends State<SampleProgresView> {
  Map<String, dynamic>? d;
  bool loading = true;
  String pesan = '';
  final Set<int> terbuka = {};
  final Map<int, GlobalKey> _kunci = {};
  bool _sudahFokus = false;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() => loading = true);
    final r = await (widget.provider ?? SampleProvider()).getProgres(widget.sampleId);
    if (!mounted) return;
    final body = r.body;
    setState(() {
      loading = false;
      if (r.status.isOk && body is Map && body['success'] == true) {
        d = Map<String, dynamic>.from(body['data']);
        pesan = '';
        if (!_sudahFokus) _pilihAwal();
      } else if (r.status.connectionError) {
        pesan = 'Tidak ada koneksi internet. Tarik ke bawah untuk mencoba lagi.';
      } else {
        pesan = body is Map ? '${body['message'] ?? body['status'] ?? 'Gagal memuat progres'}' : 'Gagal memuat progres, periksa koneksi internet.';
      }
    });
  }

  /// langkah yang langsung terbuka: yang dipilih dari detail, atau langkah pertama yang belum Done
  void _pilihAwal() {
    final langkah = _list(d?['langkah']);
    if (langkah.isEmpty) return;
    int? id = widget.fokusTaskId;
    if (id == null || !langkah.any((l) => intDari(l['task_id']) == id)) {
      final belum = langkah.firstWhere((l) => teksDari(l['status']) != 'DONE', orElse: () => langkah.first);
      id = intDari(belum['task_id']);
    }
    terbuka.add(id);
    _sudahFokus = true;
    if (widget.fokusTaskId != null) {
      final target = id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _kunci[target]?.currentContext;
        if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 350), alignment: 0.05);
      });
    }
  }

  List<Map<String, dynamic>> _list(dynamic v) =>
      v is List ? v.map((e) => Map<String, dynamic>.from(e as Map)).toList() : <Map<String, dynamic>>[];

  List<LampiranFile> _lampiran(Map<String, dynamic> l) =>
      _list(l['lampiran']).map((e) => LampiranFile.fromJson(e, langkah: teksDari(l['nama']))).toList();

  @override
  Widget build(BuildContext context) {
    final judul = widget.kode.isNotEmpty ? widget.kode : teksDari(d?['kode_sample']);
    return Scaffold(
      backgroundColor: kSlate50,
      appBar: AppBar(
        title: Column(
          children: [
            const Text('Progres Sample', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
            if (judul.isNotEmpty) Text(judul, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.white70)),
          ],
        ),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).pop()),
      ),
      body: RefreshIndicator(
        color: kPrimaryColor,
        onRefresh: _muat,
        child: loading && d == null
            ? const Center(child: CircularProgressIndicator(color: kPrimaryColor))
            : d == null
                ? SalesKosong(judul: 'Progres tidak dapat dimuat', pesan: pesan, ikon: Icons.cloud_off_rounded)
                : _isi(d!),
      ),
    );
  }

  Widget _isi(Map<String, dynamic> d) {
    final langkah = _list(d['langkah']);
    final semuaLampiran = <LampiranFile>[for (final l in langkah) ..._lampiran(l)];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      children: [
        _Ringkasan(d: d, langkah: langkah, onLampiran: semuaLampiran.isEmpty ? null : () => bukaLampiran(context, semuaLampiran, 0),
            onLangkah: (id) {
          setState(() => terbuka.add(id));
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final c = _kunci[id]?.currentContext;
            if (c != null) Scrollable.ensureVisible(c, duration: const Duration(milliseconds: 350), alignment: 0.05);
          });
        }),
        if (langkah.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: SalesCard(
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, color: kBiru),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text('Langkah pengerjaan dibuat otomatis setelah semua approver menyetujui sample.',
                        style: TextStyle(fontSize: 12.5, color: kSlate700)),
                  ),
                ],
              ),
            ),
          )
        else ...[
          SalesSectionTitle('Tahapan (${langkah.length})', ikon: Icons.science_outlined,
              aksi: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 28), foregroundColor: kPrimaryColor),
                onPressed: () => setState(() {
                  final semuaTerbuka = terbuka.length >= langkah.length;
                  terbuka.clear();
                  if (!semuaTerbuka) terbuka.addAll(langkah.map((l) => intDari(l['task_id'])));
                }),
                child: Text(terbuka.length >= langkah.length ? 'Tutup semua' : 'Buka semua',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
              )),
          for (final l in langkah) ...[
            _LangkahCard(
              key: _kunci.putIfAbsent(intDari(l['task_id']), () => GlobalKey()),
              l: l,
              lampiran: _lampiran(l),
              terbuka: terbuka.contains(intDari(l['task_id'])),
              onTap: () => setState(() {
                final id = intDari(l['task_id']);
                if (!terbuka.remove(id)) terbuka.add(id);
              }),
            ),
            const SizedBox(height: 12),
          ],
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text('Hanya untuk dilihat. Progres diperbarui oleh pelaksana / pengawas langkah lewat web.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: kSlate500, fontStyle: FontStyle.italic)),
          ),
        ],
      ],
    );
  }
}

// ============================================================================ ringkasan

class _Ringkasan extends StatelessWidget {
  const _Ringkasan({required this.d, required this.langkah, required this.onLangkah, this.onLampiran});

  final Map<String, dynamic> d;
  final List<Map<String, dynamic>> langkah;
  final void Function(int taskId) onLangkah;
  final VoidCallback? onLampiran;

  @override
  Widget build(BuildContext context) {
    final kode = teksDari(d['status_kode']);
    final w = warnaStatusSample(kode);
    final total = intDari(d['progres']);
    final selesai = intDari(d['langkah_selesai']);
    final nLampiran = intDari(d['jumlah_lampiran']);
    return SalesCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Cincin(persen: total.toDouble(), warna: total >= 100 ? kHijau : w, ukuran: 76),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(teksDari(d['nama_hotel']),
                        maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: kSlate900)),
                    const SizedBox(height: 2),
                    Text(
                        [teksDari(d['tipe_barang']), if (teksDari(d['due_date']).isNotEmpty) 'due ${fmtTanggal(teksDari(d['due_date']))}']
                            .where((e) => e.isNotEmpty)
                            .join('  •  '),
                        style: const TextStyle(fontSize: 12, color: kSlate500, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    SalesBadge(teks: teksDari(d['status_label']), warna: w, ikon: ikonStatusSample(kode)),
                  ],
                ),
              ),
            ],
          ),
          if (langkah.isNotEmpty) ...[
            const SizedBox(height: 16),
            _Stepper(langkah: langkah, onTap: onLangkah),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _Angka(ikon: Icons.task_alt_rounded, warna: kHijau, nilai: '$selesai/${langkah.length}', label: 'langkah selesai')),
                const SizedBox(width: 8),
                Expanded(
                  child: _Angka(
                    ikon: Icons.attach_file_rounded,
                    warna: kBiru,
                    nilai: '$nLampiran',
                    label: nLampiran > 0 ? 'lampiran (lihat)' : 'lampiran',
                    onTap: onLampiran,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Lingkaran progres dengan angka persen di tengah.
class _Cincin extends StatelessWidget {
  const _Cincin({required this.persen, required this.warna, this.ukuran = 64});

  final double persen;
  final Color warna;
  final double ukuran;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ukuran,
      height: ukuran,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: (persen / 100).clamp(0.0, 1.0).toDouble(),
            strokeWidth: ukuran / 10,
            backgroundColor: kSlate100,
            valueColor: AlwaysStoppedAnimation<Color>(warna),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${fmtPersen(persen)}%', style: TextStyle(fontSize: ukuran / 4.6, fontWeight: FontWeight.w900, color: kSlate900)),
                if (ukuran >= 70) const Text('progres', style: TextStyle(fontSize: 9.5, color: kSlate500, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Stepper langkah: lingkaran nomor (centang bila Done) + garis penghubung + nama & persen.
class _Stepper extends StatelessWidget {
  const _Stepper({required this.langkah, required this.onTap});

  final List<Map<String, dynamic>> langkah;
  final void Function(int taskId) onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(langkah.length, (i) {
        final l = langkah[i];
        final st = teksDari(l['status']);
        final w = warnaStatusLangkah(st);
        final p = angkaDari(l['progres']);
        // garis hijau bila langkah sebelumnya (kiri) / langkah ini (kanan) sudah Done
        const abu = Color(0xFFE2E8F0);
        final kiri = i == 0 ? Colors.transparent : (teksDari(langkah[i - 1]['status']) == 'DONE' ? kHijau : abu);
        final kanan = i == langkah.length - 1 ? Colors.transparent : (st == 'DONE' ? kHijau : abu);
        return Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => onTap(intDari(l['task_id'])),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Container(height: 3, color: kiri)),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: st == 'BELUM MULAI' ? Colors.white : w,
                        shape: BoxShape.circle,
                        border: Border.all(color: w, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: st == 'DONE'
                          ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
                          : Text('${intDari(l['nomor'])}',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: st == 'BELUM MULAI' ? w : Colors.white)),
                    ),
                    Expanded(child: Container(height: 3, color: kanan)),
                  ],
                ),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(teksDari(l['nama']),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: kSlate700, height: 1.15)),
                ),
                const SizedBox(height: 2),
                Text('${fmtPersen(p)}%', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: w)),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _Angka extends StatelessWidget {
  const _Angka({required this.ikon, required this.warna, required this.nilai, required this.label, this.onTap});

  final IconData ikon;
  final Color warna;
  final String nilai;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(color: warna.withOpacity(0.07), borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            Icon(ikon, size: 20, color: warna),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nilai, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: kSlate900, height: 1.1)),
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: kSlate500, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            if (onTap != null) Icon(Icons.chevron_right_rounded, size: 18, color: warna),
          ],
        ),
      ),
    );
  }
}

// ============================================================================ kartu langkah

class _LangkahCard extends StatelessWidget {
  const _LangkahCard({super.key, required this.l, required this.lampiran, required this.terbuka, required this.onTap});

  final Map<String, dynamic> l;
  final List<LampiranFile> lampiran;
  final bool terbuka;
  final VoidCallback onTap;

  List<Map<String, dynamic>> _list(dynamic v) =>
      v is List ? v.map((e) => Map<String, dynamic>.from(e as Map)).toList() : <Map<String, dynamic>>[];

  @override
  Widget build(BuildContext context) {
    final st = teksDari(l['status']);
    final w = warnaStatusLangkah(st);
    final p = angkaDari(l['progres']);
    final hasil = teksDari(l['hasil']);
    final nSub = intDari(l['jumlah_sub']);
    final terlambat = boolDari(l['terlambat']);
    final info = [
      if (teksDari(l['pelaksana']).isNotEmpty) teksDari(l['pelaksana']),
      if (teksDari(l['target_selesai']).isNotEmpty) 'target ${fmtTanggal(teksDari(l['target_selesai']))}',
    ].join('  •  ');

    return SalesCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ------------------------------------------------ kepala (selalu tampil)
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Cincin(persen: p, warna: w, ukuran: 46),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text('${intDari(l['nomor'])}. ${teksDari(l['nama'])}',
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: kSlate900)),
                            ),
                            SalesBadge(teks: teksDari(l['status_label']).isEmpty ? labelStatusLangkah(st) : teksDari(l['status_label']), warna: w),
                          ],
                        ),
                        if (info.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(info, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: kSlate500, fontWeight: FontWeight.w600)),
                        ],
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (nSub > 0)
                              SalesBadge(teks: 'Sub ${intDari(l['sub_selesai'])}/$nSub done', warna: kUngu, ikon: Icons.checklist_rounded),
                            if (lampiran.isNotEmpty)
                              SalesBadge(teks: '${lampiran.length} lampiran', warna: kBiru, ikon: Icons.attach_file_rounded),
                            if (hasil.isNotEmpty)
                              SalesBadge(teks: 'QC $hasil', warna: hasil == 'LULUS' ? kHijau : kMerah, ikon: hasil == 'LULUS' ? Icons.verified_rounded : Icons.cancel_rounded),
                            if (terlambat) const SalesBadge(teks: 'Terlambat', warna: kMerah, ikon: Icons.alarm_rounded),
                          ],
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: terbuka ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: const Icon(Icons.keyboard_arrow_down_rounded, color: kSlate500),
                  ),
                ],
              ),
            ),
          ),
          // ------------------------------------------------ isi (dibuka)
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: terbuka ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity),
            secondChild: terbuka ? _isi(context, w) : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }

  Widget _isi(BuildContext context, Color w) {
    final sub = _list(l['sub']);
    final riwayat = _list(l['riwayat']);
    final pricing = l['pricing'] is Map ? Map<String, dynamic>.from(l['pricing']) : null;
    final produk = l['produk'] is Map ? Map<String, dynamic>.from(l['produk']) : null;
    final mulai = teksDari(l['mulai']);
    final selesai = teksDari(l['selesai']);
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFEEF2F6)))),
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SalesInfoRow('Pelaksana', teksDari(l['pelaksana'])),
          SalesInfoRow('Pengawas', teksDari(l['pengawas'])),
          SalesInfoRow('Target', '${fmtTanggal(teksDari(l['target_mulai']))} s.d. ${fmtTanggal(teksDari(l['target_selesai']))}'),
          if (mulai.isNotEmpty || selesai.isNotEmpty)
            SalesInfoRow('Realisasi', '${mulai.isEmpty ? '-' : fmtTanggal(mulai)}${selesai.isEmpty ? '' : ' s.d. ${fmtTanggal(selesai)}'}'),
          if (teksDari(l['diperbarui']).isNotEmpty) SalesInfoRow('Diperbarui', fmtTanggal(teksDari(l['diperbarui']), denganJam: true)),
          if (teksDari(l['catatan']).isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: kSlate50, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.sticky_note_2_outlined, size: 16, color: kSlate500),
                  const SizedBox(width: 8),
                  Expanded(child: Text(teksDari(l['catatan']), style: const TextStyle(fontSize: 12.5, color: kSlate700))),
                ],
              ),
            ),
          ],

          // ---------------------------------------- sub-tahapan
          if (sub.isNotEmpty) ...[
            _JudulKecil('Sub-tahapan', ikon: Icons.checklist_rounded, kanan: 'nilai / bobot'),
            ...sub.map((x) => _SubBaris(x: x)),
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Text('Done = 100% bobot, Progress = 50% bobot, Belum = 0.', style: TextStyle(fontSize: 10.5, color: kSlate500)),
            ),
          ],

          // ---------------------------------------- hasil Pricing
          // HPP tidak ditampilkan ke sales (API juga tidak mengirimnya)
          if (pricing != null && (pricing['prosentase'] != null || pricing['harga_jual'] != null)) ...[
            const _JudulKecil('Hasil pricing', ikon: Icons.price_change_outlined),
            SalesInfoRow('Prosentase', pricing['prosentase'] == null ? '' : '${fmtAngka(angkaDari(pricing['prosentase']))}%'),
            SalesInfoRow('Harga jual / unit', pricing['harga_jual'] == null ? '' : fmtRupiah(angkaDari(pricing['harga_jual'])), tebal: true),
          ],

          // ---------------------------------------- Product & BOM
          if (produk != null) ...[
            const _JudulKecil('Product & BOM', ikon: Icons.inventory_2_outlined),
            Row(
              children: [
                SalesBadge(
                  teks: teksDari(produk['status']) == 'GENERATE' ? 'Sudah digenerate' : 'Draft',
                  warna: teksDari(produk['status']) == 'GENERATE' ? kHijau : kOranye,
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (teksDari(produk['kode_produk']).isNotEmpty) SalesInfoRow('Kode produk', teksDari(produk['kode_produk'])),
            SalesInfoRow('Nama produk', teksDari(produk['nama_produk'])),
            if (teksDari(produk['kode_bom']).isNotEmpty) SalesInfoRow('BOM', teksDari(produk['kode_bom'])),
          ],

          // ---------------------------------------- lampiran
          if (lampiran.isNotEmpty) ...[
            _JudulKecil('Lampiran (${lampiran.length})', ikon: Icons.attach_file_rounded),
            _GridLampiran(lampiran: lampiran),
          ],

          // ---------------------------------------- riwayat
          if (riwayat.isNotEmpty) ...[
            _JudulKecil('Riwayat', ikon: Icons.history_rounded),
            _Riwayat(riwayat: riwayat),
          ],
        ],
      ),
    );
  }
}

class _JudulKecil extends StatelessWidget {
  const _JudulKecil(this.judul, {required this.ikon, this.kanan = ''});

  final String judul;
  final IconData ikon;
  final String kanan;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Row(
        children: [
          Icon(ikon, size: 15, color: kPrimaryColor),
          const SizedBox(width: 6),
          Expanded(
            child: Text(judul.toUpperCase(),
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: kSlate500, letterSpacing: 1)),
          ),
          if (kanan.isNotEmpty) Text(kanan, style: const TextStyle(fontSize: 10.5, color: kSlate500)),
        ],
      ),
    );
  }
}

class _SubBaris extends StatelessWidget {
  const _SubBaris({required this.x});

  final Map<String, dynamic> x;

  @override
  Widget build(BuildContext context) {
    final st = teksDari(x['status']);
    final w = warnaStatusLangkah(st);
    final bobot = angkaDari(x['bobot']);
    final nilai = angkaDari(x['nilai']);
    final ket = [
      teksDari(x['status_label']).isEmpty ? labelStatusLangkah(st) : teksDari(x['status_label']),
      if (teksDari(x['waktu']).isNotEmpty) fmtTanggal(teksDari(x['waktu']), denganJam: true),
      if (teksDari(x['oleh']).isNotEmpty) teksDari(x['oleh']),
    ].join('  •  ');
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: st == 'BELUM' ? Colors.white : w.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: st == 'BELUM' ? const Color(0xFFE2E8F0) : w.withOpacity(0.25)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                st == 'DONE' ? Icons.check_circle_rounded : (st == 'PROGRESS' ? Icons.timelapse_rounded : Icons.radio_button_unchecked_rounded),
                size: 18,
                color: w,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(teksDari(x['nama']),
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: st == 'BELUM' ? kSlate500 : kSlate900)),
                    Text(ket, style: TextStyle(fontSize: 11, color: st == 'BELUM' ? kSlate500 : w, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text('${fmtPersen(nilai)} / ${fmtPersen(bobot)}%',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: kSlate700)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: bobot <= 0 ? 0 : (nilai / bobot).clamp(0.0, 1.0).toDouble(),
              minHeight: 4,
              backgroundColor: kSlate100,
              valueColor: AlwaysStoppedAnimation<Color>(w),
            ),
          ),
        ],
      ),
    );
  }
}

class _GridLampiran extends StatelessWidget {
  const _GridLampiran({required this.lampiran});

  final List<LampiranFile> lampiran;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: lampiran.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.82,
      ),
      itemBuilder: (_, i) => _KotakLampiran(f: lampiran[i], onTap: () => bukaLampiran(context, lampiran, i)),
    );
  }
}

class _KotakLampiran extends StatelessWidget {
  const _KotakLampiran({required this.f, required this.onTap});

  final LampiranFile f;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final w = warnaLampiran(f);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(11)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (f.gambar)
                      Image.network(
                        f.url,
                        fit: BoxFit.cover,
                        cacheWidth: 300,
                        loadingBuilder: (_, child, p) => p == null
                            ? child
                            : Container(color: kSlate100, child: const Center(child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)))),
                        errorBuilder: (_, __, ___) => Container(color: kSlate100, child: const Icon(Icons.broken_image_outlined, color: kSlate500)),
                      )
                    else
                      Container(
                        color: w.withOpacity(0.08),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(ikonLampiran(f), size: 34, color: w),
                            const SizedBox(height: 2),
                            Text(f.ekstensi.toUpperCase(), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: w)),
                          ],
                        ),
                      ),
                    if (f.terbaru)
                      Positioned(
                        top: 5,
                        left: 5,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: kBiru, borderRadius: BorderRadius.circular(6)),
                          child: const Text('terbaru', style: TextStyle(fontSize: 9, color: Colors.white, fontWeight: FontWeight.w800)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 6, 5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(f.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: kSlate900)),
                  Text(f.waktu.isEmpty ? '-' : fmtTanggal(f.waktu), maxLines: 1, style: const TextStyle(fontSize: 9.5, color: kSlate500)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Riwayat extends StatefulWidget {
  const _Riwayat({required this.riwayat});

  final List<Map<String, dynamic>> riwayat;

  @override
  State<_Riwayat> createState() => _RiwayatState();
}

class _RiwayatState extends State<_Riwayat> {
  bool semua = false;

  @override
  Widget build(BuildContext context) {
    final data = semua ? widget.riwayat : widget.riwayat.take(4).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...List.generate(data.length, (i) {
          final r = data[i];
          final st = teksDari(r['status']);
          final w = warnaStatusLangkah(st.startsWith('DONE') ? 'DONE' : st);
          final akhir = i == data.length - 1;
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 18,
                  child: Column(
                    children: [
                      Container(margin: const EdgeInsets.only(top: 4), width: 10, height: 10, decoration: BoxDecoration(color: w, shape: BoxShape.circle)),
                      if (!akhir) Expanded(child: Container(width: 2, color: const Color(0xFFE2E8F0))),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: akhir ? 0 : 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          [fmtTanggal(teksDari(r['waktu']), denganJam: true), if (teksDari(r['oleh']).isNotEmpty) teksDari(r['oleh'])].join('  •  '),
                          style: const TextStyle(fontSize: 10.5, color: kSlate500, fontWeight: FontWeight.w600),
                        ),
                        Text('${labelRiwayat(st)} • ${intDari(r['progres'])}%',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: w)),
                        if (teksDari(r['catatan']).isNotEmpty)
                          Text(teksDari(r['catatan']), style: const TextStyle(fontSize: 12, color: kSlate700)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
        if (widget.riwayat.length > 4)
          TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 30), foregroundColor: kPrimaryColor),
            onPressed: () => setState(() => semua = !semua),
            child: Text(semua ? 'Tampilkan lebih sedikit' : 'Lihat semua riwayat (${widget.riwayat.length})',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
          ),
      ],
    );
  }
}

/// status di riwayat (BELUM MULAI / PROGRESS / DONE / DONE / LULUS / ...) -> label
String labelRiwayat(String st) {
  if (st == 'BELUM MULAI') return 'Belum mulai';
  if (st == 'PROGRESS') return 'Progress';
  if (st == 'DONE') return 'Done';
  return st.isEmpty ? '-' : st[0] + st.substring(1).toLowerCase();
}
