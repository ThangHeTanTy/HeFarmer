import 'package:flutter/material.dart';

import '../../services/price_service.dart';
import '../../services/so_cong.dart';
import '../../services/so_cong_store.dart';
import '../../theme.dart';
import 'widgets.dart';

/// CHẤM CÔNG: mỗi người ba nút to Cả ngày / Nửa ngày / Nghỉ.
/// Chạm là GHI NGAY — không có nút Lưu nào để quên bấm.
class ChamCongScreen extends StatefulWidget {
  final Vu vu;
  final SoCongStore store;
  final String? ngay; // mặc định hôm nay
  const ChamCongScreen(
      {super.key, required this.vu, required this.store, this.ngay});

  @override
  State<ChamCongScreen> createState() => _ChamCongScreenState();
}

class _ChamCongScreenState extends State<ChamCongScreen> {
  late String _ngay = widget.ngay ?? todayKey();
  List<NguoiLam>? _nguoi;
  Map<int, double> _cong = {};

  @override
  void initState() {
    super.initState();
    _tai();
  }

  Future<void> _tai() async {
    final ds = (await widget.store.nguoiCuaVu(widget.vu.id))
        .where((n) => !n.an)
        .toList();
    final c = await widget.store.congNgay(widget.vu.id, _ngay);
    if (mounted) {
      setState(() {
        _nguoi = ds;
        _cong = c;
      });
    }
  }

  Future<void> _cham(NguoiLam n, double? heSo) async {
    setState(() => heSo == null ? _cong.remove(n.id) : _cong[n.id] = heSo);
    await widget.store.chamCong(n.id, _ngay, heSo);
    _tai(); // đọc lại để chắc đúng với sổ
  }

  Future<void> _caNhom() async {
    for (final n in _nguoi ?? const <NguoiLam>[]) {
      await widget.store.chamCong(n.id, _ngay, caNgay);
    }
    _tai();
  }

  void _doiNgay(int buoc) {
    final moi = shiftDay(_ngay, buoc);
    if (moi.compareTo(todayKey()) > 0) return; // không chấm trước ngày mai
    setState(() => _ngay = moi);
    _tai();
  }

  int _tienHomNay() {
    var s = 0;
    for (final n in _nguoi ?? const <NguoiLam>[]) {
      final h = _cong[n.id];
      if (h != null) s += (h * n.donGia).round();
    }
    return s;
  }

  @override
  Widget build(BuildContext context) {
    final ds = _nguoi;
    final homNay = _ngay == todayKey();
    final soCong = _cong.values.fold(0.0, (s, h) => s + h);
    return Scaffold(
      appBar: AppBar(title: const Text('Chấm công')),
      body: ds == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Row(children: [
                  _NutMuiTen(
                      Icons.chevron_left, 'Ngày trước', () => _doiNgay(-1)),
                  Expanded(
                    child: Column(children: [
                      Text(thuNgay(_ngay),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: AppFont.big,
                              fontWeight: FontWeight.w900)),
                      Text(homNay ? 'Hôm nay' : 'Đang sửa ngày cũ',
                          style: TextStyle(
                              fontSize: AppFont.small,
                              fontWeight: FontWeight.w700,
                              color:
                                  homNay ? AppColors.primary : AppColors.sell)),
                    ]),
                  ),
                  _NutMuiTen(Icons.chevron_right, 'Ngày sau',
                      homNay ? null : () => _doiNgay(1)),
                ]),
                const SizedBox(height: 12),
                if (ds.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                        'Chưa có người làm. Quay lại bấm "Thêm người" trước.',
                        style: TextStyle(
                            fontSize: AppFont.body,
                            color: AppColors.textMuted)),
                  )
                else ...[
                  NutVien('Cả nhóm làm cả ngày',
                      icon: Icons.done_all, onPressed: _caNhom),
                  const SizedBox(height: 12),
                  for (final n in ds) ...[
                    _TheNguoi(
                      nguoi: n,
                      heSo: _cong[n.id],
                      onChon: (h) => _cham(n, h),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ],
            ),
      bottomNavigationBar: ds == null || ds.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: const BoxDecoration(
                    border: Border(
                        top: BorderSide(color: AppColors.border, width: 1.5))),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  DongTien(
                      '${homNay ? 'Hôm nay' : ngayThang(_ngay)}: '
                      '${formatSoCong(soCong)} công',
                      tien(_tienHomNay()),
                      co: AppFont.big),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: NutChinh('Xong',
                        onPressed: () => Navigator.pop(context)),
                  ),
                ]),
              ),
            ),
    );
  }
}

class _NutMuiTen extends StatelessWidget {
  final IconData icon;
  final String moTa;
  final VoidCallback? onTap;
  const _NutMuiTen(this.icon, this.moTa, this.onTap);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 56,
      height: 56,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          side: const BorderSide(color: AppColors.border, width: 2),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Icon(icon, size: 30, semanticLabel: moTa),
      ),
    );
  }
}

class _TheNguoi extends StatelessWidget {
  final NguoiLam nguoi;
  final double? heSo;
  final ValueChanged<double?> onChon;
  const _TheNguoi(
      {required this.nguoi, required this.heSo, required this.onChon});

  @override
  Widget build(BuildContext context) {
    Widget nut(String chu, double? giaTri, Color mauChon) {
      final chon = heSo == giaTri;
      return Expanded(
        child: Semantics(
          selected: chon,
          button: true,
          child: OutlinedButton(
            onPressed: () => onChon(giaTri),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(48, 52),
              padding: const EdgeInsets.symmetric(horizontal: 2),
              backgroundColor: chon ? mauChon : Colors.white,
              foregroundColor: chon ? Colors.white : AppColors.text,
              side: BorderSide(
                  color: chon ? mauChon : AppColors.border, width: 2),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(chu,
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: AppFont.small + 1,
                      fontWeight: chon ? FontWeight.w900 : FontWeight.w600)),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Chữ to quá thì đơn giá tự xuống dòng dưới tên
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 8,
          children: [
            Text(nguoi.ten,
                style: const TextStyle(
                    fontSize: AppFont.body, fontWeight: FontWeight.w700)),
            Text('${formatVnd(nguoi.donGia)} đ/công',
                style: const TextStyle(
                    fontSize: AppFont.small - 1, color: AppColors.textMuted)),
          ],
        ),
        const SizedBox(height: 8),
        Row(children: [
          nut('Cả ngày', caNgay, AppColors.primary),
          const SizedBox(width: 6),
          nut('Nửa ngày', nuaNgay, AppColors.primary),
          const SizedBox(width: 6),
          nut('Nghỉ', null, AppColors.flat),
        ]),
      ]),
    );
  }
}
