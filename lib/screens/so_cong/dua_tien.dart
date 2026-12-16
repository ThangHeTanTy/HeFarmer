import 'package:flutter/material.dart';

import '../../services/price_service.dart';
import '../../services/so_cong.dart';
import '../../services/so_cong_store.dart';
import '../../theme.dart';
import 'widgets.dart';

/// ĐƯA TIỀN: chọn người → Ứng trước hay Trả công → bấm số trên bàn phím to.
class DuaTienScreen extends StatefulWidget {
  final Vu vu;
  final SoCongStore store;
  final int? nguoiId; // chọn sẵn người này
  const DuaTienScreen(
      {super.key, required this.vu, required this.store, this.nguoiId});

  @override
  State<DuaTienScreen> createState() => _DuaTienScreenState();
}

class _DuaTienScreenState extends State<DuaTienScreen> {
  List<TongNguoi>? _ds;
  int? _chon;
  LoaiDuaTien _loai = LoaiDuaTien.ung;
  int _so = 0;

  @override
  void initState() {
    super.initState();
    _chon = widget.nguoiId;
    _tai();
  }

  Future<void> _tai() async {
    final tv = await widget.store.tongVu(widget.vu.id);
    if (!mounted) return;
    setState(() {
      _ds = tv?.nguoi ?? [];
      if (_chon == null && _ds!.length == 1) _chon = _ds!.first.nguoi.id;
    });
  }

  TongNguoi? get _nguoiChon =>
      _ds?.where((t) => t.nguoi.id == _chon).firstOrNull;

  void _bam(String phim) {
    setState(() {
      if (phim == 'xoa') {
        _so ~/= 10;
      } else {
        final moi = int.parse('$_so$phim');
        if (moi < 100000000000) _so = moi; // tối đa 11 chữ số
      }
    });
  }

  Future<void> _luu() async {
    final t = _nguoiChon;
    if (t == null || _so <= 0) return;
    await widget.store
        .duaTien(t.nguoi.id, ngay: todayKey(), soTien: _so, loai: _loai);
    if (!mounted) return;
    baoNhanh(context,
        'Đã ghi: ${t.nguoi.ten} ${_loai == LoaiDuaTien.ung ? 'ứng' : 'nhận tiền công'} ${tien(_so)}');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final ds = _ds;
    final t = _nguoiChon;
    final san = t != null && _so > 0;
    return Scaffold(
      appBar: AppBar(title: const Text('Đưa tiền')),
      body: ds == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                const Text('ĐƯA CHO AI?',
                    style: TextStyle(
                        fontSize: AppFont.small,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textMuted)),
                const SizedBox(height: 6),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final x in ds)
                    _Chip(
                      x.nguoi.ten,
                      chon: x.nguoi.id == _chon,
                      onTap: () => setState(() => _chon = x.nguoi.id),
                    ),
                ]),
                if (t != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text.rich(
                        TextSpan(children: [
                          TextSpan(text: '${t.nguoi.ten} còn phải trả: '),
                          TextSpan(
                              text: tien(t.conLai),
                              style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: mauCanTra)),
                        ]),
                        style: const TextStyle(fontSize: AppFont.small)),
                  ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: _Chip('Ứng trước',
                        chon: _loai == LoaiDuaTien.ung,
                        mau: AppColors.buy,
                        cao: 52,
                        onTap: () => setState(() => _loai = LoaiDuaTien.ung)),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _Chip('Trả công',
                        chon: _loai == LoaiDuaTien.tra,
                        mau: AppColors.buy,
                        cao: 52,
                        onTap: () => setState(() => _loai = LoaiDuaTien.tra)),
                  ),
                ]),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                  decoration: BoxDecoration(
                    color: AppColors.buyBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.buy, width: 2),
                  ),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text('Số tiền',
                              style: TextStyle(
                                  fontSize: AppFont.small,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.buy)),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(tien(_so),
                              style: const TextStyle(
                                  fontSize: AppFont.huge + 2,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.buy)),
                        ),
                        Text(_so == 0 ? 'Bấm số bên dưới' : bangChu(_so),
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                                fontSize: AppFont.small - 1,
                                color: AppColors.buy)),
                      ]),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                      child: _Nhanh(
                          '100.000', () => setState(() => _so = 100000))),
                  const SizedBox(width: 6),
                  Expanded(
                      child: _Nhanh(
                          '500.000', () => setState(() => _so = 500000))),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _Nhanh(
                        'Trả hết',
                        t == null || t.conLai <= 0
                            ? null
                            : () => setState(() {
                                  _so = t.conLai;
                                  _loai = LoaiDuaTien.tra;
                                })),
                  ),
                ]),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 2.2,
                  children: [
                    for (final p in [
                      '1',
                      '2',
                      '3',
                      '4',
                      '5',
                      '6',
                      '7',
                      '8',
                      '9',
                      '000',
                      '0'
                    ])
                      _Phim(p, () => _bam(p)),
                    _Phim('xoa', () => _bam('xoa'),
                        icon: Icons.backspace_outlined),
                  ],
                ),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
              border:
                  Border(top: BorderSide(color: AppColors.border, width: 1.5))),
          child: NutChinh(
            !san
                ? (t == null ? 'Chọn người trước' : 'Nhập số tiền')
                : 'Lưu: ${t.nguoi.ten} ${_loai == LoaiDuaTien.ung ? 'ứng' : 'nhận'} ${formatVnd(_so)}',
            onPressed: san ? _luu : null,
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final bool chon;
  final VoidCallback onTap;
  final Color mau;
  final double cao;
  const _Chip(this.text,
      {required this.chon,
      required this.onTap,
      this.mau = AppColors.primary,
      this.cao = 48});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: chon,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: Size(64, cao),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          backgroundColor: chon ? mau : Colors.white,
          foregroundColor: chon ? Colors.white : AppColors.text,
          side: BorderSide(color: chon ? mau : AppColors.border, width: 2),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: AppFont.small + 1,
                fontWeight: chon ? FontWeight.w900 : FontWeight.w600)),
      ),
    );
  }
}

class _Nhanh extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  const _Nhanh(this.text, this.onTap);

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 44),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        backgroundColor: AppColors.card,
        foregroundColor: AppColors.text,
        side: const BorderSide(color: AppColors.border, width: 1.5),
        shape: const StadiumBorder(),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text,
            style: const TextStyle(
                fontSize: AppFont.small, fontWeight: FontWeight.w700)),
      ),
    );
  }
}

class _Phim extends StatelessWidget {
  final String phim;
  final VoidCallback onTap;
  final IconData? icon;
  const _Phim(this.phim, this.onTap, {this.icon});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF0F2EE),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Center(
          child: icon != null
              ? Icon(icon, size: 28, semanticLabel: 'Xoá một số')
              : Text(phim,
                  style: TextStyle(
                      fontSize: phim.length > 1 ? AppFont.big : AppFont.title,
                      fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}
