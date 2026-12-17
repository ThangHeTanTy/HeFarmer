import 'package:flutter/material.dart';

import '../../services/price_service.dart';
import '../../services/so_cong.dart';
import '../../services/so_cong_store.dart';
import '../../theme.dart';
import 'widgets.dart';

/// VIỆC KHOÁN: giao trọn một việc với số tiền đã chốt. Chỉ tính vào tiền
/// công khi đã đánh dấu XONG. Khoán cho cả nhóm: ghi người đại diện.
class ViecKhoanScreen extends StatefulWidget {
  final Vu vu;
  final SoCongStore store;
  const ViecKhoanScreen({super.key, required this.vu, required this.store});

  @override
  State<ViecKhoanScreen> createState() => _ViecKhoanScreenState();
}

class _ViecKhoanScreenState extends State<ViecKhoanScreen> {
  List<ViecKhoan>? _ds;
  Map<int, NguoiLam> _nguoi = {};
  final _ten = TextEditingController();
  final _tien = TextEditingController();
  int? _giaoCho;
  String? _loi;

  @override
  void initState() {
    super.initState();
    _tai();
  }

  @override
  void dispose() {
    _ten.dispose();
    _tien.dispose();
    super.dispose();
  }

  Future<void> _tai() async {
    final k = await widget.store.khoanCuaVu(widget.vu.id);
    final n = await widget.store.nguoiCuaVu(widget.vu.id);
    if (!mounted) return;
    setState(() {
      _ds = k;
      _nguoi = {for (final x in n) x.id: x};
      final dangLam = n.where((x) => !x.an).toList();
      if (_giaoCho == null && dangLam.length == 1) _giaoCho = dangLam.first.id;
    });
  }

  Future<void> _them() async {
    final ten = _ten.text.trim();
    final so = docSoTien(_tien.text);
    if (ten.isEmpty) return setState(() => _loi = 'Bác nhập tên việc.');
    if (_giaoCho == null) {
      return setState(() => _loi = 'Bác chọn người nhận khoán.');
    }
    if (so == null) return setState(() => _loi = 'Bác nhập số tiền đã chốt.');
    await widget.store
        .themKhoan(widget.vu.id, ten: ten, nguoiId: _giaoCho!, soTien: so);
    _ten.clear();
    _tien.clear();
    setState(() => _loi = null);
    if (mounted) {
      FocusScope.of(context).unfocus();
      baoNhanh(context, 'Đã thêm việc khoán "$ten".');
    }
    _tai();
  }

  Future<void> _xong(ViecKhoan k) async {
    final ok = await hoiLai(context,
        tieuDe: 'Việc "${k.ten}" đã xong?',
        noiDung: '${tien(k.soTien)} sẽ được tính vào tiền công của '
            '${_nguoi[k.nguoiId]?.ten ?? 'người nhận'}.',
        dongY: 'Đã xong');
    if (!ok) return;
    await widget.store.datXongKhoan(k.id, todayKey());
    _tai();
  }

  Future<void> _xoa(ViecKhoan k) async {
    final ok = await hoiLai(context,
        tieuDe: 'Xoá việc "${k.ten}"?',
        noiDung: 'Chỉ xoá khi ghi nhầm.',
        dongY: 'Xoá',
        nguyHiem: true);
    if (!ok) return;
    await widget.store.xoaKhoan(k.id);
    _tai();
  }

  @override
  Widget build(BuildContext context) {
    final ds = _ds;
    final nguoiChon = _nguoi.values.where((n) => !n.an).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Việc khoán')),
      body: ds == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                if (ds.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Text('Chưa có việc khoán nào.',
                        style: TextStyle(
                            fontSize: AppFont.body,
                            color: AppColors.textMuted)),
                  ),
                for (final k in ds) ...[
                  _TheKhoan(
                    khoan: k,
                    tenNguoi: _nguoi[k.nguoiId]?.ten ?? '—',
                    onXong: () => _xong(k),
                    onLamLai: () async {
                      await widget.store.datXongKhoan(k.id, null);
                      _tai();
                    },
                    onXoa: () => _xoa(k),
                  ),
                  const SizedBox(height: 10),
                ],
                const Divider(
                    height: 24, thickness: 1.5, color: AppColors.border),
                const Text('THÊM VIỆC KHOÁN',
                    style: TextStyle(
                        fontSize: AppFont.small,
                        fontWeight: FontWeight.w900,
                        color: AppColors.textMuted)),
                const SizedBox(height: 8),
                TextField(
                  controller: _ten,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(fontSize: AppFont.body),
                  decoration: InputDecoration(
                    labelText: 'Tên việc',
                    hintText: 'Ví dụ: hái cà phê lô sau nhà',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Giao cho',
                    style: TextStyle(
                        fontSize: AppFont.small + 1,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                if (nguoiChon.isEmpty)
                  const Text(
                      'Chưa có người làm. Quay lại bấm "Thêm người" trước.',
                      style: TextStyle(
                          fontSize: AppFont.small, color: AppColors.textMuted))
                else
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final n in nguoiChon)
                      ChoiceChip(
                        label: Text(n.ten,
                            style:
                                const TextStyle(fontSize: AppFont.small + 1)),
                        selected: _giaoCho == n.id,
                        onSelected: (_) => setState(() => _giaoCho = n.id),
                        selectedColor: AppColors.primaryLight,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 8),
                      ),
                  ]),
                const SizedBox(height: 4),
                const Text(
                    'Khoán cho cả nhóm: chọn người đại diện, nhóm tự chia.',
                    style: TextStyle(
                        fontSize: AppFont.small - 1,
                        color: AppColors.textMuted)),
                const SizedBox(height: 12),
                OTien(nhan: 'Số tiền đã chốt', controller: _tien),
                if (_loi != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(_loi!,
                        style: const TextStyle(
                            fontSize: AppFont.body, color: AppColors.down)),
                  ),
                const SizedBox(height: 12),
                NutChinh('Thêm việc khoán', icon: Icons.add, onPressed: _them),
              ],
            ),
    );
  }
}

class _TheKhoan extends StatelessWidget {
  final ViecKhoan khoan;
  final String tenNguoi;
  final VoidCallback onXong, onLamLai, onXoa;
  const _TheKhoan(
      {required this.khoan,
      required this.tenNguoi,
      required this.onXong,
      required this.onLamLai,
      required this.onXoa});

  @override
  Widget build(BuildContext context) {
    final k = khoan;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: k.xong ? AppColors.card : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: k.xong ? AppColors.border : AppColors.sell,
            width: k.xong ? 1 : 2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Text(k.ten,
                style: const TextStyle(
                    fontSize: AppFont.body, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(formatVnd(k.soTien),
                    maxLines: 1,
                    style: const TextStyle(
                        fontSize: AppFont.body, fontWeight: FontWeight.w900)),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Xoá (ghi nhầm)',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.delete_outline, color: AppColors.textMuted),
            onPressed: onXoa,
          ),
        ]),
        Text('Giao cho: $tenNguoi',
            style: const TextStyle(
                fontSize: AppFont.small, color: AppColors.textMuted)),
        const SizedBox(height: 4),
        if (k.xong) ...[
          Row(children: [
            const Icon(Icons.check, color: AppColors.up, size: 22),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                  'Xong ngày ${ngayThang(k.xongNgay!)} · đã tính vào tiền công',
                  style: const TextStyle(
                      fontSize: AppFont.small,
                      fontWeight: FontWeight.w700,
                      color: AppColors.up)),
            ),
          ]),
          // bấm nhầm "Đã xong" thì đặt lại
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onLamLai,
              style: TextButton.styleFrom(minimumSize: const Size(48, 44)),
              child: const Text('Chưa xong',
                  style: TextStyle(fontSize: AppFont.small)),
            ),
          ),
        ] else ...[
          const Text('Đang làm · chưa tính vào tiền công',
              style: TextStyle(
                  fontSize: AppFont.small,
                  fontWeight: FontWeight.w700,
                  color: AppColors.sell)),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: NutVien('Đánh dấu đã xong',
                icon: Icons.check, onPressed: onXong),
          ),
        ],
      ]),
    );
  }
}
