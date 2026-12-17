import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/price_service.dart';
import '../../services/so_cong.dart';
import '../../services/speech_service.dart';
import '../../theme.dart';

/// Các mảnh giao diện dùng chung của Sổ công — chữ to, nút to (≥ 48px).

const mauCanTra = AppColors.sell; // cam đất: "còn phải trả"

/// "1.500.000 đ"
String tien(int v) => '${formatVnd(v)} đ';

/// Nút chữ to, viền xanh (nút phụ)
class NutVien extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final Color color;
  const NutVien(this.label,
      {super.key, this.icon, this.onPressed, this.color = AppColors.primary});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        side: BorderSide(color: color, width: 2),
        foregroundColor: color,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 24), const SizedBox(width: 8)],
        Flexible(
          child: Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: AppFont.small + 1, fontWeight: FontWeight.w800)),
        ),
      ]),
    );
  }
}

/// Nút chính: nền xanh, chữ trắng to
class NutChinh extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  const NutChinh(this.label, {super.key, this.icon, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 26), const SizedBox(width: 10)],
        Flexible(
          child: Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: AppFont.big - 1, fontWeight: FontWeight.w900)),
        ),
      ]),
    );
  }
}

/// Một dòng "nhãn ........ số tiền"
class DongTien extends StatelessWidget {
  final String nhan;
  final String giaTri;
  final bool dam;
  final Color? mau;
  final double co;
  const DongTien(this.nhan, this.giaTri,
      {super.key, this.dam = false, this.mau, this.co = AppFont.body});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(
          flex: 5,
          child: Text(nhan,
              style: TextStyle(
                  fontSize: AppFont.small + 1,
                  fontWeight: dam ? FontWeight.w900 : FontWeight.w500,
                  color: dam ? AppColors.text : AppColors.textMuted)),
        ),
        const SizedBox(width: 8),
        // Số tiền luôn một dòng; chữ to quá thì tự thu nhỏ cho vừa
        Flexible(
          flex: 6,
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(giaTri,
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: co,
                      fontWeight: dam ? FontWeight.w900 : FontWeight.w700,
                      color: mau ?? AppColors.text)),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Tiêu đề nhỏ của một phần ("NGÀY CÔNG")
class TieuDeNho extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const TieuDeNho(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Row(children: [
        Expanded(
          child: Text(text.toUpperCase(),
              style: const TextStyle(
                  fontSize: AppFont.small,
                  fontWeight: FontWeight.w900,
                  color: AppColors.textMuted,
                  letterSpacing: 0.3)),
        ),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

/// Ô nhập số tiền: chỉ nhận số, hiện ngay số tiền bằng chữ bên dưới để
/// bác kiểm tra (gõ thừa một số 0 là thấy liền).
class OTien extends StatefulWidget {
  final String nhan;
  final TextEditingController controller;
  final bool autofocus;
  const OTien(
      {super.key,
      required this.nhan,
      required this.controller,
      this.autofocus = false});

  @override
  State<OTien> createState() => _OTienState();
}

class _OTienState extends State<OTien> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_doi);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_doi);
    super.dispose();
  }

  void _doi() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final v = docSoTien(widget.controller.text);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        controller: widget.controller,
        autofocus: widget.autofocus,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(11),
          _ChamNghin(),
        ],
        style:
            const TextStyle(fontSize: AppFont.big, fontWeight: FontWeight.w800),
        decoration: InputDecoration(
          labelText: widget.nhan,
          labelStyle: const TextStyle(fontSize: AppFont.body),
          suffixText: 'đ',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 4, left: 4),
        child: Text(
          v == null ? ' ' : _viHoa(moneyToWords(v)),
          style: const TextStyle(
              fontSize: AppFont.small - 1, color: AppColors.buy, height: 1.3),
        ),
      ),
    ]);
  }
}

String _viHoa(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Viết hoa chữ đầu: "hai triệu..." -> "Hai triệu..."
String bangChu(int v) => _viHoa(moneyToWords(v));

/// Tự chèn dấu chấm nghìn khi gõ: 1500000 -> 1.500.000
class _ChamNghin extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll('.', '');
    if (digits.isEmpty) return newValue.copyWith(text: '');
    final text = formatVnd(int.parse(digits));
    return TextEditingValue(
        text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

/// Hỏi lại trước khi làm việc khó quay lại. Trả về true nếu bác đồng ý.
Future<bool> hoiLai(BuildContext context,
    {required String tieuDe,
    required String noiDung,
    required String dongY,
    bool nguyHiem = false}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(tieuDe,
          style: const TextStyle(
              fontSize: AppFont.big, fontWeight: FontWeight.w900)),
      content: Text(noiDung,
          style: const TextStyle(fontSize: AppFont.body, height: 1.4)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Thôi', style: TextStyle(fontSize: AppFont.body)),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: ElevatedButton.styleFrom(
              backgroundColor: nguyHiem ? AppColors.down : AppColors.primary),
          child: Text(dongY,
              style: const TextStyle(
                  fontSize: AppFont.body,
                  fontWeight: FontWeight.w800,
                  color: Colors.white)),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Báo nhanh ở cuối màn hình
void baoNhanh(BuildContext context, String text, {bool loi = false}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(text, style: const TextStyle(fontSize: AppFont.body)),
    backgroundColor: loi ? AppColors.down : AppColors.primary,
  ));
}

/// Kết quả hộp thoại người làm
class ThongTinNguoi {
  final String ten;
  final int donGia;
  final String sdt;
  const ThongTinNguoi(this.ten, this.donGia, this.sdt);
}

/// Hộp thoại thêm / sửa người làm
Future<ThongTinNguoi?> hopThoaiNguoi(BuildContext context,
    {required String tieuDe,
    String ten = '',
    required int donGia,
    String sdt = '',
    String? ghiChuGia}) async {
  final tenCtl = TextEditingController(text: ten);
  final giaCtl = TextEditingController(text: formatVnd(donGia));
  final sdtCtl = TextEditingController(text: sdt);
  String? loi;
  final kq = await showDialog<ThongTinNguoi>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) => AlertDialog(
        title: Text(tieuDe,
            style: const TextStyle(
                fontSize: AppFont.big, fontWeight: FontWeight.w900)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: tenCtl,
              autofocus: ten.isEmpty,
              textCapitalization: TextCapitalization.words,
              style: const TextStyle(fontSize: AppFont.body),
              decoration: InputDecoration(
                labelText: 'Tên (ví dụ: Chú Năm)',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 14),
            OTien(nhan: 'Đơn giá một ngày công', controller: giaCtl),
            if (ghiChuGia != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(ghiChuGia,
                    style: const TextStyle(
                        fontSize: AppFont.small - 1,
                        color: AppColors.textMuted)),
              ),
            const SizedBox(height: 10),
            TextField(
              controller: sdtCtl,
              keyboardType: TextInputType.phone,
              style: const TextStyle(fontSize: AppFont.body),
              decoration: InputDecoration(
                labelText: 'Số điện thoại (không bắt buộc)',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            if (loi != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(loi!,
                    style: const TextStyle(
                        fontSize: AppFont.body, color: AppColors.down)),
              ),
          ]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Thôi', style: TextStyle(fontSize: AppFont.body)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () {
              final t = tenCtl.text.trim();
              final g = docSoTien(giaCtl.text);
              if (t.isEmpty) {
                setSt(() => loi = 'Bác nhập tên người làm.');
              } else if (g == null) {
                setSt(() => loi = 'Bác nhập đơn giá một ngày công.');
              } else {
                Navigator.pop(ctx, ThongTinNguoi(t, g, sdtCtl.text.trim()));
              }
            },
            child: const Text('Lưu',
                style: TextStyle(
                    fontSize: AppFont.body,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
          ),
        ],
      ),
    ),
  );
  tenCtl.dispose();
  giaCtl.dispose();
  sdtCtl.dispose();
  return kq;
}
