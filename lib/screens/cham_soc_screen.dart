import 'package:flutter/material.dart';

import '../services/alert_service.dart';
import '../services/cham_soc.dart';
import '../services/cham_soc_store.dart';
import '../services/weather_service.dart';
import '../theme.dart';
import 'cham_soc/cam_nang_screen.dart';
import 'cham_soc/chung.dart';
import 'cham_soc/dau_hieu.dart';
import 'cham_soc/them_vuon.dart';
import 'cham_soc/viec_screen.dart';
import 'so_cong/widgets.dart';

/// TAB CHĂM SÓC: bác khai trồng gì, nuôi gì; app cho biết tuần này cần làm
/// gì. Mọi thứ đọc từ trong máy nên mở là thấy, thời tiết tới sau thì điền
/// thêm vào.
class ChamSocScreen extends StatefulWidget {
  final int refreshTick;

  /// Chỉ đổi trong test
  final Future<WeatherData?> Function() taiThoiTiet;
  final DateTime Function() bayGio;

  const ChamSocScreen({
    super.key,
    this.refreshTick = 0,
    this.taiThoiTiet = thoiTietChoViec,
    this.bayGio = DateTime.now,
  });

  @override
  State<ChamSocScreen> createState() => _ChamSocScreenState();
}

class _ChamSocScreenState extends State<ChamSocScreen> {
  CamNang? _cn;
  List<Vuon> _ds = const [];
  WeatherData? _tt;

  @override
  void initState() {
    super.initState();
    _nap();
  }

  @override
  void didUpdateWidget(covariant ChamSocScreen old) {
    super.didUpdateWidget(old);
    // Bấm lại vào tab: có thể đã sang ngày mới, hoặc vừa đặt vị trí
    if (widget.refreshTick != old.refreshTick) {
      setState(() {});
      _napThoiTiet();
    }
  }

  Future<void> _nap() async {
    final (cn, ds) = await (docCamNang(), docVuon()).wait;
    if (!mounted) return;
    setState(() {
      _cn = cn;
      _ds = ds;
    });
    if (ds.isNotEmpty) ghiDaNhacTuan(now: widget.bayGio()); // đã tự xem rồi
    _napThoiTiet();
    final moi = await capNhatCamNang();
    if (moi != null && mounted) setState(() => _cn = moi);
  }

  Future<void> _napThoiTiet() async {
    if (_ds.isEmpty) return;
    final w = await widget.taiThoiTiet();
    if (w != null && mounted) setState(() => _tt = w);
  }

  Future<void> _ghi(List<Vuon> ds) async {
    final batTat = ds.isEmpty != _ds.isEmpty;
    setState(() => _ds = ds);
    await luuVuon(ds);
    if (batTat) {
      setupBackgroundCheck(); // có vườn thì mới cần Android đánh thức để nhắc
      ghiDaNhacTuan(now: widget.bayGio());
      _napThoiTiet();
    }
  }

  void _thay(Vuon v) =>
      _ghi([for (final x in _ds) x.id == v.id ? v : x]);

  Future<void> _them(Loai l) async {
    final kq = await moTrang<KetQuaVuon>(
        context, ThemVuonScreen(loai: l, homNay: widget.bayGio()));
    if (kq != null) _ghi([..._ds, kq.vuon]);
  }

  Future<void> _sua(Loai l, Vuon v) async {
    final kq = await moTrang<KetQuaVuon>(
        context, ThemVuonScreen(loai: l, cu: v, homNay: widget.bayGio()));
    if (kq == null) return;
    if (kq.xoa) {
      _ghi([for (final x in _ds) if (x.id != v.id) x]);
    } else {
      _thay(kq.vuon);
    }
  }

  void _xong(Vuon v, Viec viec) {
    _thay(v.danhDauXong(viec.id, widget.bayGio()));
    final m = ScaffoldMessenger.of(context);
    m.hideCurrentSnackBar();
    m.showSnackBar(SnackBar(
      backgroundColor: AppColors.primary,
      content: Text('Đã ghi: ${viec.ten}',
          style: const TextStyle(fontSize: AppFont.body)),
      action: SnackBarAction(
        label: 'Hoàn lại',
        textColor: Colors.white,
        onPressed: () => _boXong(v.id, viec),
      ),
    ));
  }

  void _boXong(String vuonId, Viec viec) {
    for (final v in _ds) {
      if (v.id == vuonId) return _thay(v.boDanhDau(viec.id));
    }
  }

  Future<void> _moViec(Loai l, Vuon v, Viec viec, TrangThai? tt) async {
    final xong = await moTrang<bool>(
        context,
        ViecScreen(
          cn: _cn!,
          loai: l,
          vuon: v,
          viec: viec,
          trangThai: tt,
          thoiTiet: tt == TrangThai.canLam
              ? ghepThoiTiet(viec, _tt, widget.bayGio())
              : null,
        ));
    if (xong == true && mounted) _xong(v, viec);
  }

  @override
  Widget build(BuildContext context) {
    final cn = _cn;
    if (cn == null) return const SizedBox.shrink(); // vài phần nghìn giây
    final homNay = widget.bayGio();
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
      children: [
        if (_ds.isEmpty)
          const Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: Text(
              'Bác trồng gì, nuôi gì? Khai một lần, app sẽ nhắc tuần này '
              'cần làm việc gì.',
              style: TextStyle(
                  fontSize: AppFont.big,
                  height: 1.4,
                  fontWeight: FontWeight.w700),
            ),
          ),
        for (final v in _ds)
          if (cn.tim(v.loai) case final l?)
            _TheVuon(
              loai: l,
              vuon: v,
              homNay: homNay,
              thoiTiet: _tt,
              onSua: () => _sua(l, v),
              onXong: (viec) => _xong(v, viec),
              onBoXong: (viec) => _boXong(v.id, viec),
              onMo: (viec, tt) => _moViec(l, v, viec, tt),
              onDauHieu: () => moTrang(context, DauHieuScreen(cn: cn, loai: l)),
              onCamNang: () => moTrang(
                  context,
                  CamNangScreen(
                      cn: cn,
                      loai: l,
                      dangO: giaiDoanCua(l, v, homNay)?.id)),
            ),
        for (final l in cn.loai)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ds.isEmpty
                ? NutChinh('${l.icon}  Tôi ${l.laCay ? 'trồng' : 'nuôi'} '
                    '${l.ten.toLowerCase()}', onPressed: () => _them(l))
                : NutVien('Thêm ${l.ten.toLowerCase()}',
                    icon: Icons.add, onPressed: () => _them(l)),
          ),
        // Chưa khai gì vẫn tra được bệnh: lúc gấp không bắt khai trước
        if (_ds.isEmpty) ...[
          const TieuDeNho('Cần tra ngay'),
          for (final l in cn.loai) ...[
            NutVien('👀 ${l.ten}: thấy dấu hiệu lạ',
                onPressed: () =>
                    moTrang(context, DauHieuScreen(cn: cn, loai: l))),
            const SizedBox(height: 10),
          ],
        ],
        if (_ds.isNotEmpty && _tt == null)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
              '📍 Vào tab "Tôi" đặt Vị trí của tôi thì app xem luôn thời tiết, '
              'báo ngày nào hợp để bón phân, tưới, phơi.',
              style: TextStyle(
                  fontSize: AppFont.small,
                  height: 1.4,
                  color: AppColors.textMuted),
            ),
          ),
        DongDuyet(cn),
      ],
    );
  }
}

/// Thẻ một vườn / đàn
class _TheVuon extends StatelessWidget {
  final Loai loai;
  final Vuon vuon;
  final DateTime homNay;
  final WeatherData? thoiTiet;
  final VoidCallback onSua;
  final ValueChanged<Viec> onXong;
  final ValueChanged<Viec> onBoXong;
  final void Function(Viec, TrangThai?) onMo;
  final VoidCallback onDauHieu;
  final VoidCallback onCamNang;

  const _TheVuon({
    required this.loai,
    required this.vuon,
    required this.homNay,
    required this.thoiTiet,
    required this.onSua,
    required this.onXong,
    required this.onBoXong,
    required this.onMo,
    required this.onDauHieu,
    required this.onCamNang,
  });

  @override
  Widget build(BuildContext context) {
    final ds = tinhViec(loai, vuon, homNay);
    List<ViecCuaVuon> loc(TrangThai t) =>
        [for (final v in ds) if (v.trangThai == t) v];
    final canLam = loc(TrangThai.canLam);
    final sapToi = loc(TrangThai.sapToi)
      ..sort((a, b) => a.ngay!.compareTo(b.ngay!));
    final daXong = loc(TrangThai.daXong);
    final moiNgay = viecMoiNgay(loai, vuon, homNay);
    final gd = giaiDoanCua(loai, vuon, homNay);

    return Khung(mau: Colors.white, vien: AppColors.primary, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(loai.icon, style: const TextStyle(fontSize: 34)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(vuon.ten.isEmpty ? loai.ten : vuon.ten,
                style: const TextStyle(
                    fontSize: AppFont.big,
                    height: 1.2,
                    fontWeight: FontWeight.w900,
                    color: AppColors.text)),
            Text(
                [
                  if (vuon.ten.isNotEmpty) loai.ten,
                  if (gd != null) gd.ten,
                ].join(' · '),
                style: const TextStyle(
                    fontSize: AppFont.small,
                    height: 1.3,
                    color: AppColors.textMuted)),
          ]),
        ),
        IconButton(
          tooltip: 'Sửa',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: const Icon(Icons.edit, size: 26, color: AppColors.primary),
          onPressed: onSua,
        ),
      ]),
      const SizedBox(height: 10),
      // Để trên cùng: lúc con, cây có chuyện thì không phải cuộn đi tìm
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            flex: 3,
            child: ElevatedButton(
              onPressed: onDauHieu,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.sell,
                foregroundColor: Colors.white,
                minimumSize: const Size(48, 56),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('👀 Thấy dấu hiệu lạ',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: AppFont.small + 1,
                      fontWeight: FontWeight.w900)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
              flex: 2, child: NutVien('📖 Cẩm nang', onPressed: onCamNang)),
        ]),
      ),
      if (nenHoiLaiCo(loai, vuon, homNay)) ...[
        const SizedBox(height: 8),
        NutVien('${loai.ten} sang cỡ khác chưa? Chạm để xem lại',
            color: chuVang, onPressed: onSua),
      ],
      TieuDeNho(canLam.isEmpty
          ? 'Tuần này'
          : 'Tuần này cần làm ${canLam.length} việc'),
      if (canLam.isEmpty)
        const Text('✅ Không có việc gì gấp. Bác cứ thong thả.',
            style: TextStyle(fontSize: AppFont.body, height: 1.4)),
      for (final v in canLam)
        _DongViec(
          v,
          loi: ghepThoiTiet(v.viec, thoiTiet, homNay),
          onMo: () => onMo(v.viec, v.trangThai),
          onXong: () => onXong(v.viec),
        ),
      if (daXong.isNotEmpty) ...[
        const TieuDeNho('Đã làm'),
        for (final v in daXong)
          Row(children: [
            Expanded(
              child: Text('✅ ${v.viec.ten}',
                  style: const TextStyle(
                      fontSize: AppFont.body,
                      height: 1.3,
                      color: AppColors.textMuted)),
            ),
            TextButton(
              onPressed: () => onBoXong(v.viec),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: const Text('Hoàn lại',
                  style: TextStyle(
                      fontSize: AppFont.small, fontWeight: FontWeight.w800)),
            ),
          ]),
      ],
      if (moiNgay.isNotEmpty) ...[
        const TieuDeNho('Mỗi ngày'),
        for (final v in moiNgay) _DongPhu(v.icon, v.ten, v.tom),
      ],
      if (sapToi.isNotEmpty) ...[
        const TieuDeNho('Sắp tới'),
        for (final v in sapToi)
          InkWell(
            onTap: () => onMo(v.viec, v.trangThai),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(children: [
                Expanded(
                  child: Text('${v.viec.icon} ${v.viec.ten}',
                      style: const TextStyle(
                          fontSize: AppFont.body, height: 1.3)),
                ),
                const SizedBox(width: 8),
                Text('từ ${ngayThang(v.ngay!)}',
                    style: const TextStyle(
                        fontSize: AppFont.small,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textMuted)),
              ]),
            ),
          ),
      ],
    ]);
  }
}

class _DongPhu extends StatelessWidget {
  final String icon;
  final String ten;
  final String tom;
  const _DongPhu(this.icon, this.ten, this.tom);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text.rich(
          TextSpan(children: [
            TextSpan(
                text: '$icon $ten. ',
                style: const TextStyle(fontWeight: FontWeight.w800)),
            TextSpan(text: tom),
          ]),
          style: const TextStyle(
              fontSize: AppFont.body, height: 1.35, color: AppColors.text),
        ),
      );
}

/// Một việc cần làm: chạm vào chữ để xem cách làm, chạm ô bên phải khi xong
class _DongViec extends StatelessWidget {
  final ViecCuaVuon v;
  final LoiThoiTiet? loi;
  final VoidCallback onMo;
  final VoidCallback onXong;
  const _DongViec(this.v,
      {required this.loi, required this.onMo, required this.onXong});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 8),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onMo,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${v.viec.icon} ${v.viec.ten}',
                            style: const TextStyle(
                                fontSize: AppFont.body + 1,
                                height: 1.25,
                                fontWeight: FontWeight.w900,
                                color: AppColors.text)),
                        const SizedBox(height: 3),
                        Text(v.viec.tom,
                            style: const TextStyle(
                                fontSize: AppFont.small + 1,
                                height: 1.3,
                                color: AppColors.text)),
                        if (loi != null) ...[
                          const SizedBox(height: 6),
                          DongThoiTiet(loi!),
                        ],
                        const SizedBox(height: 4),
                        Text(
                            v.ngay == null
                                ? 'Xem cách làm ›'
                                : 'Đến hết ${ngayThang(v.ngay!)} · Xem cách làm ›',
                            style: const TextStyle(
                                fontSize: AppFont.small,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Semantics(
              button: true,
              label: 'Đã làm xong ${v.viec.ten}',
              excludeSemantics: true,
              child: Material(
                color: AppColors.primaryLight,
                child: InkWell(
                  onTap: onXong,
                  child: const SizedBox(
                    width: 64,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_box_outline_blank,
                            size: 34, color: AppColors.primary),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Xong',
                              style: TextStyle(
                                  fontSize: AppFont.small,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      );
}
