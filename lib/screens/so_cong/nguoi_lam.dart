import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/account_service.dart';
import '../../services/price_service.dart';
import '../../services/so_cong.dart';
import '../../services/so_cong_store.dart';
import '../../services/speech_service.dart';
import '../../theme.dart';
import 'dua_tien.dart';
import 'widgets.dart';

/// "mười hai công rưỡi", "mười một công", "nửa công"
String docSoCong(double v) {
  final nguyen = v.floor();
  final ruoi = v - nguyen >= 0.5;
  if (nguyen == 0) return ruoi ? 'nửa công' : 'không công';
  final chu = moneyToWords(nguyen).replaceAll(' đồng', '');
  return '$chu công${ruoi ? ' rưỡi' : ''}';
}

/// Câu đọc to cho một người
String cauDocNguoi(TongNguoi t) {
  final b = StringBuffer('${t.nguoi.ten}: ${docSoCong(t.soCong)}');
  if (t.tienCong > 0) b.write(', tiền công ${moneyToWords(t.tienCong)}');
  if (t.tienKhoan > 0) b.write(', tiền khoán ${moneyToWords(t.tienKhoan)}');
  if (t.daDua > 0) b.write(', đã đưa ${moneyToWords(t.daDua)}');
  b.write(t.conLai > 0
      ? '. Còn phải trả ${moneyToWords(t.conLai)}.'
      : t.conLai == 0
          ? '. Đã trả đủ.'
          : '. Đã đưa dư ${moneyToWords(-t.conLai)}.');
  return b.toString();
}

/// TỪNG NGƯỜI LÀM: tiền công, khoán, tiền đã đưa, còn phải trả
class NguoiLamScreen extends StatefulWidget {
  final Vu vu;
  final int nguoiId;
  final SoCongStore store;
  final bool chiXem; // vụ cũ: chỉ xem (vẫn ghi được tiền trả nốt)
  const NguoiLamScreen(
      {super.key,
      required this.vu,
      required this.nguoiId,
      required this.store,
      this.chiXem = false});

  @override
  State<NguoiLamScreen> createState() => _NguoiLamScreenState();
}

class _NguoiLamScreenState extends State<NguoiLamScreen> {
  TongNguoi? _t;
  List<ViecKhoan> _khoanDangLam = [];

  @override
  void initState() {
    super.initState();
    _tai();
  }

  Future<void> _tai() async {
    final tv = await widget.store.tongVu(widget.vu.id);
    final t = tv?.nguoi.where((x) => x.nguoi.id == widget.nguoiId).firstOrNull;
    if (!mounted) return;
    if (t == null) {
      Navigator.pop(context); // người đã được bỏ khỏi danh sách
      return;
    }
    setState(() {
      _t = t;
      _khoanDangLam = t.viecKhoan.where((k) => !k.xong).toList();
    });
  }

  Future<void> _sua() async {
    final n = _t!.nguoi;
    final kq = await hopThoaiNguoi(context,
        tieuDe: 'Sửa ${n.ten}',
        ten: n.ten,
        donGia: n.donGia,
        sdt: n.sdt,
        ghiChuGia:
            'Đổi giá chỉ tính cho ngày chấm từ nay, ngày cũ giữ giá cũ.');
    if (kq == null) return;
    await widget.store
        .suaNguoi(n.id, ten: kq.ten, donGia: kq.donGia, sdt: kq.sdt);
    _tai();
  }

  Future<void> _bo() async {
    final n = _t!.nguoi;
    final ok = await hoiLai(context,
        tieuDe: 'Bỏ ${n.ten} khỏi danh sách?',
        noiDung:
            'Người đã có ngày công hay tiền đưa thì chỉ ẩn đi, tiền của vụ '
            'không đổi. Còn nợ tiền thì vẫn hiện ở trang Sổ công cho tới khi trả đủ.',
        dongY: 'Bỏ khỏi danh sách',
        nguyHiem: true);
    if (!ok) return;
    await widget.store.boNguoi(n.id);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _xoaDua(DuaTien d) async {
    final ok = await hoiLai(context,
        tieuDe: 'Xoá lần đưa tiền này?',
        noiDung: '${d.tenLoai} ${tien(d.soTien)} ngày ${ngayThang(d.ngay)}. '
            'Chỉ xoá khi ghi nhầm.',
        dongY: 'Xoá',
        nguyHiem: true);
    if (!ok) return;
    await widget.store.xoaDuaTien(d.id);
    _tai();
  }

  @override
  Widget build(BuildContext context) {
    final t = _t;
    return Scaffold(
      appBar: AppBar(
        title: Text(t?.nguoi.ten ?? ''),
        actions: [
          if (t != null && !widget.chiXem) ...[
            IconButton(
                tooltip: 'Sửa tên, đơn giá',
                icon: const Icon(Icons.edit, size: 26),
                onPressed: _sua),
            PopupMenuButton<String>(
              tooltip: 'Thêm',
              onSelected: (_) => _bo(),
              itemBuilder: (_) => const [
                PopupMenuItem(
                    value: 'bo',
                    child: Text('Bỏ khỏi danh sách',
                        style: TextStyle(fontSize: AppFont.body))),
              ],
            ),
          ],
        ],
      ),
      body: t == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primary, width: 2),
                  ),
                  child: Column(children: _dongTinh(t)),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: NutVien('Đọc to',
                        icon: Icons.volume_up,
                        color: AppColors.buy,
                        onPressed: () => speak(cauDocNguoi(t))),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: NutChinh('Gửi phiếu',
                        icon: Icons.ios_share,
                        onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) =>
                                    PhieuCongScreen(vu: widget.vu, tong: t)))),
                  ),
                ]),
                if (!widget.chiXem || t.conLai > 0) ...[
                  const SizedBox(height: 8),
                  NutVien(t.conLai > 0 ? 'Đưa tiền (ứng / trả)' : 'Đưa tiền',
                      icon: Icons.payments_outlined, onPressed: () async {
                    await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => DuaTienScreen(
                                vu: widget.vu,
                                store: widget.store,
                                nguoiId: t.nguoi.id)));
                    _tai();
                  }),
                ],
                TieuDeNho('Ngày công · ${t.ngayCong.length} ngày'),
                if (t.ngayCong.isEmpty)
                  const _Trong('Chưa chấm ngày công nào.'),
                for (final c in t.ngayCong)
                  _Dong(
                    trai: ngayThang(c.ngay),
                    giua: c.heSo == caNgay ? 'Cả ngày' : 'Nửa ngày',
                    phai: formatVnd(c.tien),
                  ),
                if (_khoanDangLam.isNotEmpty) ...[
                  TieuDeNho('Việc khoán đang làm (chưa tính)'),
                  for (final k in _khoanDangLam)
                    _Dong(trai: '', giua: k.ten, phai: formatVnd(k.soTien)),
                ],
                TieuDeNho('Tiền đã đưa'),
                if (t.duaTien.isEmpty) const _Trong('Chưa đưa tiền lần nào.'),
                for (final d in t.duaTien)
                  _Dong(
                    trai: ngayThang(d.ngay),
                    giua: d.ghiChu.isEmpty
                        ? d.tenLoai
                        : '${d.tenLoai} · ${d.ghiChu}',
                    phai: formatVnd(d.soTien),
                    onXoa: widget.chiXem ? null : () => _xoaDua(d),
                  ),
                if (!widget.chiXem) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(children: [
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Đơn giá: ${tien(t.nguoi.donGia)}/công',
                                  style: const TextStyle(
                                      fontSize: AppFont.small + 1,
                                      fontWeight: FontWeight.w700)),
                              const Text(
                                  'Đổi giá chỉ tính từ hôm nay, ngày cũ giữ giá cũ',
                                  style: TextStyle(
                                      fontSize: AppFont.small - 1,
                                      color: AppColors.textMuted)),
                            ]),
                      ),
                      TextButton(
                        onPressed: _sua,
                        style: TextButton.styleFrom(
                            minimumSize: const Size(56, 48)),
                        child: const Text('Sửa',
                            style: TextStyle(
                                fontSize: AppFont.body,
                                fontWeight: FontWeight.w900)),
                      ),
                    ]),
                  ),
                ],
              ],
            ),
    );
  }

  List<Widget> _dongTinh(TongNguoi t) {
    final g = t.donGiaChung;
    return [
      DongTien(
          g != null
              ? '${formatSoCong(t.soCong)} công × ${formatVnd(g)}'
              : '${formatSoCong(t.soCong)} công',
          formatVnd(t.tienCong)),
      for (final k in t.khoanXong)
        DongTien('Khoán: ${k.ten}', formatVnd(k.soTien)),
      if (t.daDua > 0)
        DongTien(t.daUng == t.daDua ? 'Đã ứng' : 'Đã đưa (ứng, trả)',
            '− ${formatVnd(t.daDua)}',
            mau: AppColors.down),
      const Divider(height: 1, color: AppColors.border),
      DongTien(
          t.conLai >= 0 ? 'Còn phải trả' : 'Đã đưa dư', tien(t.conLai.abs()),
          dam: true, mau: mauCanTra, co: AppFont.title + 2),
    ];
  }
}

class _Trong extends StatelessWidget {
  final String text;
  const _Trong(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(text,
            style: const TextStyle(
                fontSize: AppFont.small, color: AppColors.textMuted)),
      );
}

class _Dong extends StatelessWidget {
  final String trai, giua, phai;
  final VoidCallback? onXoa;
  const _Dong(
      {required this.trai, required this.giua, required this.phai, this.onXoa});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border))),
      child: Row(children: [
        if (trai.isNotEmpty)
          SizedBox(
            width: 64,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(trai,
                  maxLines: 1,
                  style: const TextStyle(
                      fontSize: AppFont.small + 1,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        Expanded(
            flex: 5,
            child: Text(giua,
                style: const TextStyle(fontSize: AppFont.small + 1))),
        const SizedBox(width: 6),
        Flexible(
          flex: 4,
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(phai,
                  maxLines: 1,
                  style: const TextStyle(
                      fontSize: AppFont.small + 1,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        ),
        if (onXoa != null)
          IconButton(
            tooltip: 'Xoá (ghi nhầm)',
            icon: const Icon(Icons.delete_outline, color: AppColors.textMuted),
            onPressed: onXoa,
          ),
      ]),
    );
  }
}

/// PHIẾU CÔNG: tờ biên nhận vẽ thành ảnh để gửi qua Zalo cho người làm
/// tự kiểm tra trước khi nhận tiền.
class PhieuCongScreen extends StatefulWidget {
  final Vu vu;
  final TongNguoi tong;
  const PhieuCongScreen({super.key, required this.vu, required this.tong});

  @override
  State<PhieuCongScreen> createState() => _PhieuCongScreenState();
}

class _PhieuCongScreenState extends State<PhieuCongScreen> {
  final _khung = GlobalKey();
  String _chuVuon = '';
  bool _dangGui = false;

  @override
  void initState() {
    super.initState();
    currentProfile().then((p) {
      if (mounted) setState(() => _chuVuon = p.name);
    });
  }

  Future<void> _gui() async {
    setState(() => _dangGui = true);
    try {
      final ro =
          _khung.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await ro.toImage(pixelRatio: 3);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      await SharePlus.instance.share(ShareParams(
        files: [
          XFile.fromData(png!.buffer.asUint8List(), mimeType: 'image/png')
        ],
        fileNameOverrides: ['phieu-cong.png'],
        text: 'Phiếu công ${widget.tong.nguoi.ten} — ${widget.vu.ten}',
      ));
    } catch (_) {
      if (mounted) {
        baoNhanh(context, 'Chưa gửi được phiếu. Bác thử lại nhé.', loi: true);
      }
    } finally {
      if (mounted) setState(() => _dangGui = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.tong;
    return Scaffold(
      backgroundColor: const Color(0xFFE9ECE7),
      appBar: AppBar(title: const Text('Phiếu công')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Ảnh này sẽ được gửi đi',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: AppFont.small, color: AppColors.textMuted)),
          const SizedBox(height: 8),
          RepaintBoundary(
            key: _khung,
            child: PhieuCong(
                vu: widget.vu, tong: t, chuVuon: _chuVuon, ngayLap: todayKey()),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Row(children: [
            Expanded(
              child: NutVien('Đọc to',
                  icon: Icons.volume_up,
                  color: AppColors.buy,
                  onPressed: () => speak(cauDocNguoi(t))),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: NutChinh(_dangGui ? 'Đang tạo ảnh...' : 'Gửi qua Zalo…',
                  icon: Icons.send, onPressed: _dangGui ? null : _gui),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Tờ phiếu công (cũng là nội dung ảnh gửi đi)
class PhieuCong extends StatelessWidget {
  final Vu vu;
  final TongNguoi tong;
  final String chuVuon;
  final String ngayLap;
  const PhieuCong(
      {super.key,
      required this.vu,
      required this.tong,
      required this.chuVuon,
      required this.ngayLap});

  @override
  Widget build(BuildContext context) {
    final t = tong;
    final cacNgay = t.ngayCong.map((c) => c.ngay).toList()..sort();
    final tu = cacNgay.isEmpty ? vu.batDau : cacNgay.first;
    final den = cacNgay.isEmpty ? ngayLap : cacNgay.last;
    final g = t.donGiaChung;
    const chu = TextStyle(fontSize: AppFont.small, color: AppColors.text);
    const so =
        TextStyle(fontSize: AppFont.small + 1, fontWeight: FontWeight.w700);
    Widget dong(String a, String b, {bool dam = false, Color? mau}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Expanded(
                flex: 5,
                child: Text(a,
                    style:
                        dam ? chu.copyWith(fontWeight: FontWeight.w800) : chu)),
            const SizedBox(width: 6),
            Flexible(
              flex: 4,
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(b,
                      maxLines: 1,
                      style: so.copyWith(
                          color: mau,
                          fontWeight: dam ? FontWeight.w900 : null)),
                ),
              ),
            ),
          ]),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
              color: Color(0x1F000000), blurRadius: 16, offset: Offset(0, 4))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('PHIẾU CÔNG',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: AppFont.small,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                color: AppColors.primary)),
        Text(t.nguoi.ten,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: AppFont.title + 2, fontWeight: FontWeight.w900)),
        Text('${vu.ten} · ${ngayThang(tu)} – ${ngayThang(den)}',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: AppFont.small, color: AppColors.textMuted)),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Divider(height: 1, thickness: 1.5, color: AppColors.border),
        ),
        dong(
            g != null
                ? 'Ngày công: ${formatSoCong(t.soCong)} × ${formatVnd(g)}'
                : 'Ngày công: ${formatSoCong(t.soCong)} công',
            formatVnd(t.tienCong)),
        for (final k in t.khoanXong)
          dong('Khoán: ${k.ten}', formatVnd(k.soTien)),
        if (t.khoanXong.isNotEmpty || t.duaTien.isNotEmpty) ...[
          const Divider(height: 10, color: AppColors.border),
          dong('Cộng', formatVnd(t.tong), dam: true),
        ],
        for (final d in t.duaTien.reversed)
          dong('${d.tenLoai} ngày ${ngayThang(d.ngay)}',
              '− ${formatVnd(d.soTien)}',
              mau: AppColors.down),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
              color: AppColors.sellBg, borderRadius: BorderRadius.circular(10)),
          child: Column(children: [
            Text(t.conLai >= 0 ? 'Còn nhận' : 'Đã nhận dư',
                style: const TextStyle(
                    fontSize: AppFont.small,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF6B3700))),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(tien(t.conLai.abs()),
                  style: const TextStyle(
                      fontSize: AppFont.huge,
                      fontWeight: FontWeight.w900,
                      color: mauCanTra)),
            ),
            Text(bangChu(t.conLai.abs()),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: AppFont.small - 1, color: Color(0xFF6B3700))),
          ]),
        ),
        const SizedBox(height: 10),
        Text(
          '${chuVuon.isEmpty ? '' : 'Chủ vườn: $chuVuon · '}lập ngày ${ngayDayDu(ngayLap)}\n'
          'bằng app HeFarmer · sổ để tự theo dõi',
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: AppFont.small - 2,
              color: AppColors.textMuted,
              height: 1.4),
        ),
      ]),
    );
  }
}
