import 'package:flutter/material.dart';

import '../../../components/custom_dialog.dart';
import '../../../style/colors.dart';
import '../../sales_module/shared/sales_ui.dart';
import '../providers/approval_kunjungan_provider.dart';
import 'approval_kunjungan_menu.dart';

/// VERSI 78: Approval Jadwal Kunjungan per sales — sama dengan menu web "Activity Approval" (kunjungan_approvals).
/// Untuk role SALES MANAGER (anggota timnya; tanpa tim = semua sales) dan SALES SUPPORT (semua sales).
///  - tab Jadwal: jadwal activity yang menunggu approval, dikelompokkan per sales; setujui / tolak satu atau banyak
///    sekaligus (pilih per jadwal, per sales, atau semua). Tolak wajib alasan (dikirim ke sales).
///  - tab Perubahan Lokasi: lokasi bertemu yang diubah sales dari HP (VERSI 53), setujui / tolak.
///  - tab Riwayat: keputusan Anda 30 hari terakhir.
class ApprovalKunjunganView extends StatefulWidget {
  const ApprovalKunjunganView({super.key, this.tab = 'JADWAL', this.provider});

  /// tab awal: JADWAL | LOKASI | RIWAYAT
  final String tab;

  /// boleh diisi provider tiruan (widget test); default ApprovalKunjunganProvider()
  final ApprovalKunjunganProvider? provider;

  @override
  State<ApprovalKunjunganView> createState() => _ApprovalKunjunganViewState();
}

class _ApprovalKunjunganViewState extends State<ApprovalKunjunganView> {
  late String tab;
  bool loading = true;
  bool proses = false;
  String pesan = '';
  String lingkup = '';
  String cari = '';
  final cariC = TextEditingController();

  List<Map<String, dynamic>> grupJadwal = [];
  List<Map<String, dynamic>> lokasi = [];
  List<Map<String, dynamic>> grupRiwayat = [];
  Map<String, int> jumlah = {'JADWAL': 0, 'LOKASI': 0};

  final Set<int> dipilih = {};
  final Set<int> dipilihLokasi = {};
  final Set<int> tertutup = {}; // sales_id yang kelompoknya diciutkan
  bool _pertama = true;

  ApprovalKunjunganProvider get _api => widget.provider ?? ApprovalKunjunganProvider();

  @override
  void initState() {
    super.initState();
    tab = ['JADWAL', 'LOKASI', 'RIWAYAT'].contains(widget.tab) ? widget.tab : 'JADWAL';
    _muat();
  }

  @override
  void dispose() {
    cariC.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------ data

  List<Map<String, dynamic>> _list(dynamic v) =>
      (v is List ? v : const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  Future<void> _muat() async {
    setState(() => loading = true);
    final riwayat = tab == 'RIWAYAT';
    final r = await _api.getDaftar(riwayat ? 'RIWAYAT' : 'MENUNGGU');
    if (!mounted) return;
    final body = r.body;
    setState(() {
      loading = false;
      if (r.status.isOk && body is Map && body['success'] == true) {
        pesan = '';
        lingkup = teksDari(body['lingkup']);
        final j = body['jumlah'] is Map ? body['jumlah'] as Map : const {};
        jumlah = {'JADWAL': intDari(j['jadwal']), 'LOKASI': intDari(j['lokasi'])};
        ApprovalKunjunganBadge.menunggu.value = intDari(j['total']); // badge menu beranda ikut diperbarui
        final grup = _list(body['sales'])
            .map((g) => {...g, 'data': _list(g['data'])})
            .toList();
        if (riwayat) {
          grupRiwayat = grup;
        } else {
          grupJadwal = grup;
          lokasi = _list(body['lokasi']);
          // buang pilihan yang sudah tidak menunggu
          final adaJadwal = grupJadwal.expand((g) => g['data'] as List).map((e) => intDari(e['kunjungan_id'])).toSet();
          dipilih.retainWhere(adaJadwal.contains);
          final adaLokasi = lokasi.map((e) => intDari(e['kunjungan_id'])).toSet();
          dipilihLokasi.retainWhere(adaLokasi.contains);
          // dibuka pertama kali (mis. dari notifikasi perubahan lokasi): jadwal kosong tetapi ada lokasi -> tab lokasi
          if (_pertama && tab == 'JADWAL' && grupJadwal.isEmpty && lokasi.isNotEmpty) tab = 'LOKASI';
        }
        _pertama = false;
      } else if (r.status.connectionError) {
        pesan = 'Jaringan internet bermasalah, tarik ke bawah untuk mencoba lagi.';
      } else {
        pesan = body is Map ? '${body['message'] ?? body['status'] ?? 'Gagal memuat data'}' : 'Gagal memuat data.';
      }
    });
  }

  bool _cocok(Map<String, dynamic> k) {
    if (cari.isEmpty) return true;
    final t = '${k['nama_sales']} ${k['nama_customer']} ${k['lokasi']} ${k['jenis']} ${k['nama_pendamping']}'.toLowerCase();
    return t.contains(cari.toLowerCase());
  }

  List<Map<String, dynamic>> _saring(List<Map<String, dynamic>> grup) {
    final hasil = <Map<String, dynamic>>[];
    for (final g in grup) {
      final namaCocok = cari.isNotEmpty && teksDari(g['nama_sales']).toLowerCase().contains(cari.toLowerCase());
      final data = (g['data'] as List).cast<Map<String, dynamic>>().where((k) => namaCocok || _cocok(k)).toList();
      if (data.isNotEmpty) hasil.add({...g, 'data': data});
    }
    return hasil;
  }

  // ------------------------------------------------------------------ keputusan

  /// dialog konfirmasi; null = batal, '' / teks = alasan.
  /// Ditutup dengan Navigator.pop (bukan Get.back: di GetX 4.6.6 Get.back menutup snackbar lebih dulu, lihat v75).
  Future<String?> _konfirmasi({required int n, required bool tolak, required bool modeLokasi}) async {
    final alasan = TextEditingController();
    final objek = modeLokasi ? 'perubahan lokasi' : 'jadwal kunjungan';
    String galat = '';
    final hasil = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          title: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: (tolak ? kMerah : kHijau).withOpacity(0.12),
                child: Icon(tolak ? Icons.close_rounded : Icons.check_rounded, color: tolak ? kMerah : kHijau),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(tolak ? 'Tolak $objek' : 'Setujui $objek',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5)),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$n $objek dipilih.', style: const TextStyle(color: kSlate500, fontSize: 13)),
              if (tolak || modeLokasi) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: alasan,
                  maxLines: 3,
                  autofocus: tolak,
                  onChanged: (_) {
                    if (galat.isNotEmpty) setDialog(() => galat = '');
                  },
                  decoration: InputDecoration(
                    hintText: tolak
                        ? (modeLokasi ? 'Alasan menolak lokasi (wajib)' : 'Apa yang harus diperbaiki sales? (wajib)')
                        : 'Catatan (opsional)',
                    errorText: galat.isEmpty ? null : galat,
                    filled: true,
                    fillColor: kSlate50,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
              ],
              if (tolak && !modeLokasi) ...[
                const SizedBox(height: 8),
                const Text('Alasan dikirim ke sales. Sales memperbaiki jadwal lalu mengajukan ulang.',
                    style: TextStyle(color: kSlate500, fontSize: 11.5)),
              ],
            ],
          ),
          actions: [
            TextButton(
                style: TextButton.styleFrom(foregroundColor: kSlate500),
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Batal')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: tolak ? kMerah : kHijau,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              onPressed: () {
                if (tolak && alasan.text.trim().isEmpty) {
                  setDialog(() => galat = 'Alasan penolakan wajib diisi');
                  return;
                }
                Navigator.of(ctx).pop(alasan.text.trim());
              },
              child: Text(tolak ? 'Tolak' : 'Setujui'),
            ),
          ],
        ),
      ),
    );
    return hasil;
  }

  Future<void> _putuskan(List<int> ids, String keputusan, {bool modeLokasi = false}) async {
    if (ids.isEmpty || proses) return;
    final alasan = await _konfirmasi(n: ids.length, tolak: keputusan == 'REJECT', modeLokasi: modeLokasi);
    if (alasan == null) return;
    setState(() => proses = true);
    final p = _api;
    final r = modeLokasi ? await p.putuskanLokasi(ids, keputusan, alasan) : await p.putuskan(ids, keputusan, alasan);
    if (!mounted) return;
    setState(() => proses = false);
    final body = r.body;
    if (r.status.isOk && body is Map && intDari(body['berhasil']) > 0) {
      (modeLokasi ? dipilihLokasi : dipilih).removeAll(ids);
      if (intDari(body['gagal']) > 0) {
        dialogWarning('Sebagian berhasil', '${body['message']}');
      } else {
        dialogSuccess('Berhasil', '${body['message']}');
      }
    } else if (r.status.connectionError) {
      dialogError('Tidak ada koneksi', 'Jaringan internet bermasalah, silahkan cek koneksi internet!');
    } else {
      dialogWarning('Gagal', body is Map ? '${body['message'] ?? body['status'] ?? 'Gagal'}' : 'Gagal');
    }
    _muat();
  }

  // ------------------------------------------------------------------ tampilan

  @override
  Widget build(BuildContext context) {
    final pilihan = tab == 'LOKASI' ? dipilihLokasi : dipilih;
    final adaAksi = tab != 'RIWAYAT' && pilihan.isNotEmpty;
    return Scaffold(
      backgroundColor: kSlate50,
      appBar: AppBar(
        title: const Text('Approval Kunjungan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: kPrimaryColor,
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(onPressed: loading ? null : _muat, icon: const Icon(Icons.refresh_rounded), tooltip: 'Muat ulang'),
        ],
      ),
      bottomNavigationBar: adaAksi ? _barAksi(pilihan.toList(), tab == 'LOKASI') : null,
      body: Column(
        children: [
          _ringkasan(),
          const SizedBox(height: 12),
          SalesFilterChips(
            pilihan: const {'JADWAL': 'Jadwal', 'LOKASI': 'Perubahan Lokasi', 'RIWAYAT': 'Riwayat'},
            aktif: tab,
            jumlah: {'JADWAL': jumlah['JADWAL'] ?? 0, 'LOKASI': jumlah['LOKASI'] ?? 0},
            onPilih: _gantiTab,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: SalesSearchBox(
              controller: cariC,
              hint: 'Cari sales, customer, lokasi…',
              onChanged: (v) => setState(() => cari = v.trim()),
            ),
          ),
          if (proses) const LinearProgressIndicator(color: kPrimaryColor, minHeight: 2),
          Expanded(
            child: RefreshIndicator(
              color: kPrimaryColor,
              onRefresh: _muat,
              child: loading
                  ? const Center(child: CircularProgressIndicator(color: kPrimaryColor))
                  : pesan.isNotEmpty
                      ? _kosongScroll('Gagal memuat', pesan, Icons.wifi_off_rounded)
                      : tab == 'LOKASI'
                          ? _daftarLokasi()
                          : _daftarGrup(tab == 'RIWAYAT' ? grupRiwayat : grupJadwal, tab == 'RIWAYAT'),
            ),
          ),
        ],
      ),
    );
  }

  void _gantiTab(String k) {
    if (k == tab) return;
    final perluMuat = (k == 'RIWAYAT') != (tab == 'RIWAYAT');
    setState(() => tab = k);
    if (perluMuat || (k == 'RIWAYAT')) _muat();
  }

  Widget _ringkasan() {
    final teksLingkup = lingkup == 'TIM'
        ? 'Jadwal anggota tim Anda'
        : lingkup == 'SEMUA'
            ? 'Jadwal semua sales'
            : 'Memuat…';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      decoration: const BoxDecoration(
        color: kPrimaryColor,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups_2_rounded, color: Colors.white70, size: 16),
              const SizedBox(width: 6),
              Text(teksLingkup, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _kotakAngka('Jadwal menunggu', jumlah['JADWAL'] ?? 0, Icons.event_note_rounded, kOranye,
                    () => _gantiTab('JADWAL')),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _kotakAngka('Perubahan lokasi', jumlah['LOKASI'] ?? 0, Icons.wrong_location_rounded, kUngu,
                    () => _gantiTab('LOKASI')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kotakAngka(String label, int n, IconData ikon, Color warna, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: warna.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                child: Icon(ikon, color: warna, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(loading ? '-' : '$n',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: kSlate900)),
                    Text(label,
                        style: const TextStyle(fontSize: 11.5, color: kSlate500, height: 1.15),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kosongScroll(String judul, String isi, IconData ikon) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 40),
        SalesKosong(judul: judul, pesan: isi, ikon: ikon),
      ],
    );
  }

  Widget _barAksi(List<int> ids, bool modeLokasi) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 12, offset: const Offset(0, -3))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${ids.length} ${modeLokasi ? 'perubahan lokasi' : 'jadwal'} dipilih',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: kSlate700),
                      overflow: TextOverflow.ellipsis),
                ),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: kSlate500),
                  onPressed: () => setState(() => (modeLokasi ? dipilihLokasi : dipilih).clear()),
                  child: const Text('Batal pilih'),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: kMerah,
                        side: const BorderSide(color: kMerah),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: proses ? null : () => _putuskan(ids, 'REJECT', modeLokasi: modeLokasi),
                    icon: const Icon(Icons.close_rounded),
                    label: Text('Tolak (${ids.length})'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: kHijau,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: proses ? null : () => _putuskan(ids, 'APPROVE', modeLokasi: modeLokasi),
                    icon: const Icon(Icons.check_rounded),
                    label: Text('Setujui (${ids.length})'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ tab jadwal & riwayat

  Widget _daftarGrup(List<Map<String, dynamic>> semua, bool riwayat) {
    final grup = _saring(semua);
    if (grup.isEmpty) {
      return _kosongScroll(
        cari.isNotEmpty ? 'Tidak ditemukan' : (riwayat ? 'Belum ada riwayat' : 'Semua jadwal sudah diputuskan'),
        cari.isNotEmpty
            ? 'Tidak ada jadwal yang cocok dengan "$cari".'
            : (riwayat
                ? 'Keputusan approval Anda 30 hari terakhir akan muncul di sini.'
                : 'Jadwal kunjungan baru dari sales akan muncul di sini.'),
        riwayat ? Icons.history_rounded : Icons.event_available_rounded,
      );
    }
    final semuaId = grup.expand((g) => g['data'] as List).map((e) => intDari((e as Map)['kunjungan_id'])).toList();
    final semuaDipilih = semuaId.isNotEmpty && semuaId.every(dipilih.contains);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
      children: [
        if (!riwayat)
          Row(
            children: [
              Expanded(
                child: Text('${semuaId.length} jadwal · ${grup.length} sales',
                    style: const TextStyle(color: kSlate500, fontSize: 12.5, fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: kPrimaryColor),
                onPressed: () => setState(() => semuaDipilih ? dipilih.removeAll(semuaId) : dipilih.addAll(semuaId)),
                icon: Icon(semuaDipilih ? Icons.remove_done_rounded : Icons.done_all_rounded, size: 18),
                label: Text(semuaDipilih ? 'Batal pilih semua' : 'Pilih semua'),
              ),
            ],
          ),
        ...grup.map((g) => _kartuSales(g, riwayat)),
      ],
    );
  }

  Widget _kartuSales(Map<String, dynamic> g, bool riwayat) {
    final salesId = intDari(g['sales_id']);
    final nama = teksDari(g['nama_sales']);
    final data = (g['data'] as List).cast<Map<String, dynamic>>();
    final ids = data.map((e) => intDari(e['kunjungan_id'])).toList();
    final nPilih = ids.where(dipilih.contains).length;
    final terbuka = !tertutup.contains(salesId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: nPilih > 0 ? kPrimaryColor.withOpacity(0.5) : const Color(0xFFE2E8F0)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          children: [
            InkWell(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              onTap: () => setState(() => terbuka ? tertutup.add(salesId) : tertutup.remove(salesId)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: kPrimaryColor.withOpacity(0.12),
                      child: Text(inisial(nama),
                          style: const TextStyle(color: kPrimaryColor, fontWeight: FontWeight.w900, fontSize: 14)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(nama,
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: kSlate900),
                              overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 2),
                          Text(
                              riwayat
                                  ? '${data.length} keputusan'
                                  : nPilih > 0
                                      ? '${data.length} jadwal menunggu · $nPilih dipilih'
                                      : '${data.length} jadwal menunggu',
                              style: const TextStyle(fontSize: 12, color: kSlate500)),
                        ],
                      ),
                    ),
                    if (!riwayat)
                      Checkbox(
                        value: nPilih == 0 ? false : (nPilih == ids.length ? true : null),
                        tristate: true,
                        activeColor: kPrimaryColor,
                        onChanged: (_) =>
                            setState(() => nPilih == ids.length ? dipilih.removeAll(ids) : dipilih.addAll(ids)),
                      ),
                    Icon(terbuka ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: kSlate500),
                  ],
                ),
              ),
            ),
            if (terbuka) ...[
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              ...data.map((k) => _barisJadwal(k, riwayat)),
              if (!riwayat && data.length > 1)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                              foregroundColor: kMerah,
                              side: BorderSide(color: kMerah.withOpacity(0.6)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          onPressed: proses ? null : () => _putuskan(ids, 'REJECT'),
                          child: Text('Tolak semua (${ids.length})', style: const TextStyle(fontSize: 12.5)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: kHijau,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          onPressed: proses ? null : () => _putuskan(ids, 'APPROVE'),
                          child: Text('Setujui semua (${ids.length})', style: const TextStyle(fontSize: 12.5)),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  /// label tanggal relatif: Hari ini / Besok / 3 hari lagi / Lewat 2 hari
  (String, Color) _labelTanggal(String tgl) {
    final d = DateTime.tryParse(tgl);
    if (d == null) return ('', kSlate500);
    final now = DateTime.now();
    final selisih = DateTime(d.year, d.month, d.day).difference(DateTime(now.year, now.month, now.day)).inDays;
    if (selisih == 0) return ('Hari ini', kOranye);
    if (selisih == 1) return ('Besok', kBiru);
    if (selisih > 1) return ('$selisih hari lagi', kSlate500);
    return ('Lewat ${-selisih} hari', kMerah);
  }

  Widget _barisJadwal(Map<String, dynamic> k, bool riwayat) {
    final id = intDari(k['kunjungan_id']);
    final pilih = dipilih.contains(id);
    final tgl = teksDari(k['tgl_awal']);
    final rel = _labelTanggal(tgl);
    final status = teksDari(k['status_approval']);
    return InkWell(
      onTap: riwayat ? null : () => setState(() => pilih ? dipilih.remove(id) : dipilih.add(id)),
      child: Container(
        color: pilih ? kPrimaryColor.withOpacity(0.05) : null,
        padding: const EdgeInsets.fromLTRB(6, 10, 14, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!riwayat)
              Checkbox(
                value: pilih,
                activeColor: kPrimaryColor,
                onChanged: (v) => setState(() => v == true ? dipilih.add(id) : dipilih.remove(id)),
              )
            else
              const SizedBox(width: 8),
            // tanggal
            Container(
              width: 52,
              margin: const EdgeInsets.only(top: 4, right: 10),
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(color: kSlate100, borderRadius: BorderRadius.circular(12)),
              child: Column(
                children: [
                  Text(tgl.length >= 10 ? tgl.substring(8, 10) : '-',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: kSlate900)),
                  Text(fmtTanggal(tgl).split(' ').skip(1).join(' '),
                      style: const TextStyle(fontSize: 10, color: kSlate500), textAlign: TextAlign.center),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(teksDari(k['nama_customer']),
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: kSlate900)),
                      ),
                      if (riwayat)
                        SalesBadge(teks: status == 'APPROVE' ? 'DISETUJUI' : 'DITOLAK', warna: status == 'APPROVE' ? kHijau : kMerah)
                      else if (rel.$1.isNotEmpty)
                        Text(rel.$1, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: rel.$2)),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(teksDari(k['jenis']), style: const TextStyle(fontSize: 12, color: kPrimaryColor, fontWeight: FontWeight.w600)),
                  if (teksDari(k['lokasi']).isNotEmpty) _ikonTeks(Icons.place_outlined, teksDari(k['lokasi'])),
                  if (teksDari(k['notulen']).isNotEmpty) _ikonTeks(Icons.notes_rounded, teksDari(k['notulen'])),
                  if (teksDari(k['nama_pendamping']).isNotEmpty)
                    _ikonTeks(Icons.people_alt_outlined,
                        'Pendamping: ${teksDari(k['nama_pendamping'])}${teksDari(k['status_pendamping']).isNotEmpty ? ' (${teksDari(k['status_pendamping'])})' : ''}'),
                  if (riwayat && teksDari(k['alasan_tolak']).isNotEmpty)
                    _ikonTeks(Icons.info_outline_rounded, 'Alasan: ${teksDari(k['alasan_tolak'])}', warna: kMerah),
                  if (riwayat && teksDari(k['approval_time']).isNotEmpty)
                    _ikonTeks(Icons.schedule_rounded, 'Diputuskan ${fmtTanggal(teksDari(k['approval_time']), denganJam: true)}'),
                  if (!riwayat) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (boolDari(k['diajukan_ulang'])) const SalesBadge(teks: 'DIAJUKAN ULANG', warna: kBiru),
                        if (boolDari(k['sudah_checkin'])) SalesBadge(teks: teksDari(k['status']), warna: kHijau),
                        if (boolDari(k['ada_perubahan_lokasi'])) const SalesBadge(teks: 'LOKASI BERUBAH', warna: kUngu),
                        if (boolDari(k['tindak_lanjut'])) const SalesBadge(teks: 'TINDAK LANJUT', warna: kSlate500),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 34,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                  foregroundColor: kMerah,
                                  side: BorderSide(color: kMerah.withOpacity(0.6)),
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                              onPressed: proses ? null : () => _putuskan([id], 'REJECT'),
                              child: const Text('Tolak', style: TextStyle(fontSize: 12.5)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SizedBox(
                            height: 34,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: kHijau,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                              onPressed: proses ? null : () => _putuskan([id], 'APPROVE'),
                              child: const Text('Setujui', style: TextStyle(fontSize: 12.5)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ikonTeks(IconData ikon, String teks, {Color warna = kSlate500}) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ikon, size: 14, color: warna),
          const SizedBox(width: 5),
          Expanded(child: Text(teks, style: TextStyle(fontSize: 12, color: warna == kSlate500 ? kSlate700 : warna))),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------ tab perubahan lokasi

  Widget _daftarLokasi() {
    final data = lokasi.where(_cocok).toList();
    if (data.isEmpty) {
      return _kosongScroll(
        cari.isNotEmpty ? 'Tidak ditemukan' : 'Tidak ada perubahan lokasi',
        cari.isNotEmpty
            ? 'Tidak ada perubahan lokasi yang cocok dengan "$cari".'
            : 'Lokasi bertemu yang diubah sales dari HP akan muncul di sini.',
        Icons.location_off_outlined,
      );
    }
    final ids = data.map((e) => intDari(e['kunjungan_id'])).toList();
    final semua = ids.every(dipilihLokasi.contains);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('${data.length} perubahan lokasi',
                  style: const TextStyle(color: kSlate500, fontSize: 12.5, fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: kPrimaryColor),
              onPressed: () => setState(() => semua ? dipilihLokasi.removeAll(ids) : dipilihLokasi.addAll(ids)),
              icon: Icon(semua ? Icons.remove_done_rounded : Icons.done_all_rounded, size: 18),
              label: Text(semua ? 'Batal pilih semua' : 'Pilih semua'),
            ),
          ],
        ),
        ...data.map(_kartuLokasi),
      ],
    );
  }

  Widget _kartuLokasi(Map<String, dynamic> k) {
    final id = intDari(k['kunjungan_id']);
    final pilih = dipilihLokasi.contains(id);
    final jarak = teksDari(k['jarak_checkin']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SalesCard(
        padding: const EdgeInsets.fromLTRB(6, 12, 14, 12),
        onTap: () => setState(() => pilih ? dipilihLokasi.remove(id) : dipilihLokasi.add(id)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              value: pilih,
              activeColor: kPrimaryColor,
              onChanged: (v) => setState(() => v == true ? dipilihLokasi.add(id) : dipilihLokasi.remove(id)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(teksDari(k['nama_customer']),
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: kSlate900)),
                  const SizedBox(height: 2),
                  Text('${teksDari(k['nama_sales'])} · ${fmtTanggal(teksDari(k['tgl_awal']))}',
                      style: const TextStyle(fontSize: 12, color: kSlate500)),
                  const SizedBox(height: 10),
                  _lokasiBaris('Lokasi awal', teksDari(k['lokasi_awal']), kSlate500, Icons.radio_button_unchecked_rounded),
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Container(width: 2, height: 12, color: const Color(0xFFE2E8F0)),
                  ),
                  _lokasiBaris('Lokasi baru', teksDari(k['lokasi_baru']), kUngu, Icons.place_rounded),
                  if (teksDari(k['alasan_ubah_lokasi']).isNotEmpty)
                    _ikonTeks(Icons.chat_bubble_outline_rounded, 'Alasan: ${teksDari(k['alasan_ubah_lokasi'])}'),
                  if (teksDari(k['waktu_ubah_lokasi']).isNotEmpty)
                    _ikonTeks(Icons.schedule_rounded, 'Diubah ${fmtTanggal(teksDari(k['waktu_ubah_lokasi']), denganJam: true)}'),
                  if (jarak.isNotEmpty) _ikonTeks(Icons.straighten_rounded, 'Jarak check-in dari lokasi: $jarak m'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                              foregroundColor: kMerah,
                              side: BorderSide(color: kMerah.withOpacity(0.6)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          onPressed: proses ? null : () => _putuskan([id], 'REJECT', modeLokasi: true),
                          child: const Text('Tolak'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: kHijau,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          onPressed: proses ? null : () => _putuskan([id], 'APPROVE', modeLokasi: true),
                          child: const Text('Setujui'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _lokasiBaris(String label, String isi, Color warna, IconData ikon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(ikon, size: 14, color: warna),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 10.5, color: warna, fontWeight: FontWeight.w700)),
              Text(isi.isEmpty ? '-' : isi, style: const TextStyle(fontSize: 12.5, color: kSlate900)),
            ],
          ),
        ),
      ],
    );
  }
}
