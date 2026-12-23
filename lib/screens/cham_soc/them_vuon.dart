import 'package:flutter/material.dart';

import '../../services/cham_soc.dart';
import '../../theme.dart';
import '../so_cong/widgets.dart';
import 'viec_screen.dart';

/// Kết quả: vườn đã lưu, hoặc bác bấm xoá
typedef KetQuaVuon = ({Vuon vuon, bool xoa});

/// KHAI VƯỜN / ĐÀN: chỉ chạm chọn, không bắt gõ gì (tên là tuỳ thích)
class ThemVuonScreen extends StatefulWidget {
  final Loai loai;
  final Vuon? cu; // sửa vườn đã khai
  final DateTime homNay;
  ThemVuonScreen({super.key, required this.loai, this.cu, DateTime? homNay})
      : homNay = homNay ?? DateTime.now();

  @override
  State<ThemVuonScreen> createState() => _ThemVuonScreenState();
}

class _ThemVuonScreenState extends State<ThemVuonScreen> {
  late final _ten = TextEditingController(text: widget.cu?.ten ?? '');
  late String? _gd = widget.cu == null
      ? null
      : giaiDoanCua(widget.loai, widget.cu!, widget.homNay)?.id;
  late bool _nuoiLau = widget.cu != null && widget.cu!.ngayNhap == null;
  late DateTime _ngay = widget.cu?.ngayNhap ?? chiNgay(widget.homNay);

  Loai get _l => widget.loai;

  @override
  void dispose() {
    _ten.dispose();
    super.dispose();
  }

  void _luu() {
    final g = _l.timGiaiDoan(_gd)!;
    final cu = widget.cu;
    final doiGiaiDoan =
        cu == null || giaiDoanCua(_l, cu, widget.homNay)?.id != g.id;
    final v = Vuon(
      id: cu?.id ?? 'v${DateTime.now().microsecondsSinceEpoch}',
      loai: _l.id,
      ten: _ten.text.trim(),
      // Sửa tên mà không đổi tuổi thì giữ nguyên năm trồng cũ
      namTrong: !_l.laCay
          ? null
          : doiGiaiDoan
              ? widget.homNay.year - (g.tuNam ?? 1) + 1
              : cu.namTrong,
      ngayNhap: _l.laCay || _nuoiLau ? null : _ngay,
      giaiDoan: _l.laCay ? null : g.id,
      // Bấm Lưu nghĩa là bác vừa xem lại cỡ -> đếm lại từ hôm nay
      giaiDoanTu: _l.laCay ? null : chiNgay(widget.homNay),
      xong: cu?.xong ?? const {},
    );
    Navigator.pop<KetQuaVuon>(context, (vuon: v, xoa: false));
  }

  Future<void> _xoa() async {
    final ok = await hoiLai(context,
        tieuDe: 'Bỏ khỏi danh sách?',
        noiDung: _l.laCay
            ? 'App sẽ thôi nhắc việc cho vườn này và xoá các ngày đã ghi.'
            : 'App sẽ thôi nhắc việc cho đàn này và xoá các ngày đã ghi. '
                'Bán hết lứa thì nhớ khử trùng, để trống chuồng ít nhất 7 ngày.',
        dongY: 'Bỏ đi',
        nguyHiem: true);
    if (ok && mounted) {
      Navigator.pop<KetQuaVuon>(context, (vuon: widget.cu!, xoa: true));
    }
  }

  String _phu(GiaiDoan g) {
    if (!_l.laCay) return g.moTa;
    final nam = widget.homNay.year - (g.tuNam ?? 1) + 1;
    return g == _l.giaiDoan.last ? 'Trồng từ $nam trở về trước' : 'Trồng năm $nam';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.cu == null
              ? 'Thêm ${_l.ten.toLowerCase()}'
              : 'Sửa ${_l.ten.toLowerCase()}')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
        children: [
          _hoi(_l.laCay
              ? '${_l.icon} Vườn của bác trồng năm nào?'
              : '${_l.icon} ${_l.ten} của bác đang cỡ nào?'),
          for (final g in _l.giaiDoan)
            OChon(
              chon: _gd == g.id,
              ten: g.ten,
              phu: _phu(g),
              onTap: () => setState(() => _gd = g.id),
            ),
          if (!_l.laCay) ...[
            const SizedBox(height: 10),
            _hoi('Đem về ngày nào?'),
            OChon(
              chon: !_nuoiLau,
              ten: 'Mới đem về',
              phu: 'Ngày ${ngayThang(_ngay)}/${_ngay.year}',
              onTap: () => setState(() => _nuoiLau = false),
              duoi: _nuoiLau
                  ? null
                  : Row(children: [
                      Expanded(
                        child: NutVien('Lùi 1 ngày',
                            onPressed: () => setState(
                                () => _ngay = congNgay(_ngay, -1))),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: NutVien('Tới 1 ngày',
                            onPressed:
                                _ngay.isBefore(chiNgay(widget.homNay))
                                    ? () => setState(
                                        () => _ngay = congNgay(_ngay, 1))
                                    : null),
                      ),
                    ]),
            ),
            OChon(
              chon: _nuoiLau,
              ten: 'Nuôi hơn một tháng rồi',
              phu: 'Hoặc nhà tự gây giống',
              onTap: () => setState(() => _nuoiLau = true),
            ),
          ],
          const SizedBox(height: 10),
          _hoi('Đặt tên cho dễ nhớ (không bắt buộc)'),
          TextField(
            controller: _ten,
            maxLength: 40,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontSize: AppFont.big),
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              counterText: '',
              hintText: _l.laCay ? 'Rẫy sau nhà, 8 sào' : 'Chuồng dưới, 20 con',
            ),
          ),
          const SizedBox(height: 18),
          NutChinh('Lưu', icon: Icons.check, onPressed: _gd == null ? null : _luu),
          if (_gd == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Bác chạm chọn một ô ở trên trước nhé.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: AppFont.small, color: AppColors.textMuted)),
            ),
          if (widget.cu != null) ...[
            const SizedBox(height: 14),
            NutVien(_l.laCay ? 'Bỏ vườn này' : 'Đã bán hết, bỏ đàn này',
                icon: Icons.delete_outline,
                color: AppColors.down,
                onPressed: _xoa),
          ],
        ],
      ),
    );
  }

  Widget _hoi(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(t,
            style: const TextStyle(
                fontSize: AppFont.big,
                height: 1.3,
                fontWeight: FontWeight.w900,
                color: AppColors.primary)),
      );
}

/// Ô chọn to, chạm đâu trong ô cũng được
class OChon extends StatelessWidget {
  final bool chon;
  final String ten;
  final String phu;
  final VoidCallback onTap;
  final Widget? duoi;
  const OChon({
    super.key,
    required this.chon,
    required this.ten,
    required this.phu,
    required this.onTap,
    this.duoi,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: chon ? AppColors.primaryLight : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
                color: chon ? AppColors.primary : AppColors.border,
                width: chon ? 2.4 : 1.4),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Icon(
                        chon
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        size: 30,
                        color: chon ? AppColors.primary : AppColors.textMuted),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(ten,
                              style: const TextStyle(
                                  fontSize: AppFont.body + 1,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text)),
                          Text(phu,
                              style: const TextStyle(
                                  fontSize: AppFont.small,
                                  height: 1.3,
                                  color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                  ]),
                  if (duoi != null) ...[const SizedBox(height: 10), duoi!],
                ],
              ),
            ),
          ),
        ),
      );
}
