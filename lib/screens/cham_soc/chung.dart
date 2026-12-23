import 'package:flutter/material.dart';

import '../../services/cham_soc.dart';
import '../../services/cham_soc_store.dart';
import '../../services/speech_service.dart';
import '../../theme.dart';
import '../so_cong/widgets.dart';

/// Các mảnh giao diện dùng chung của mục Chăm sóc.

const nenVang = Color(0xFFFFF6DC);
const chuVang = Color(0xFF7A4F00);

/// Nhắc rằng nội dung chưa có người chuyên môn duyệt. Trường `duyet` trong
/// cam_nang.json được điền thì tự đổi thành tên người duyệt.
class DongDuyet extends StatelessWidget {
  final CamNang cn;
  const DongDuyet(this.cn, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cn.daDuyet ? AppColors.primaryLight : nenVang,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          cn.daDuyet
              ? '✅ Nội dung đã duyệt: ${cn.duyet}'
              : '✏️ Bản thử: nội dung chưa có cán bộ chuyên môn duyệt. '
                  'Bác hỏi thêm khuyến nông, thú y trước khi làm theo.',
          style: TextStyle(
              fontSize: AppFont.small,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: cn.daDuyet ? AppColors.primary : chuVang),
        ),
      );
}

/// Khung thẻ bo góc
class Khung extends StatelessWidget {
  final List<Widget> children;
  final Color mau;
  final Color vien;
  const Khung(
      {super.key,
      required this.children,
      this.mau = AppColors.card,
      this.vien = AppColors.border});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: mau,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: vien, width: vien == AppColors.border ? 1 : 2),
        ),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );
}

/// Các bước có đánh số, chữ to
class CacBuoc extends StatelessWidget {
  final List<String> buoc;
  final Color mau;
  const CacBuoc(this.buoc, {super.key, this.mau = AppColors.primary});

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final (i, b) in buoc.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: mau, shape: BoxShape.circle),
                child: Text('${i + 1}',
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: Colors.white)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(b,
                    style: const TextStyle(
                        fontSize: AppFont.body,
                        height: 1.4,
                        color: AppColors.text)),
              ),
            ]),
          ),
      ]);
}

/// Dòng gạch đầu dòng
class CacY extends StatelessWidget {
  final List<String> y;
  const CacY(this.y, {super.key});

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final b in y)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('•  ',
                  style: TextStyle(
                      fontSize: AppFont.body,
                      height: 1.4,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary)),
              Expanded(
                child: Text(b,
                    style: const TextStyle(
                        fontSize: AppFont.body,
                        height: 1.4,
                        color: AppColors.text)),
              ),
            ]),
          ),
      ]);
}

/// Nguồn tài liệu ở cuối mỗi trang
class DongNguon extends StatelessWidget {
  final List<Nguon> nguon;
  const DongNguon(this.nguon, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 12),
        child: Text(
          'Soạn theo: ${nguon.map((n) => n.ten).join('; ')}.',
          style: const TextStyle(
              fontSize: AppFont.small,
              height: 1.35,
              color: AppColors.textMuted),
        ),
      );
}

/// Nút loa trên thanh tiêu đề: đọc to cả trang; rời trang thì im
class NutNghe extends StatefulWidget {
  final String text;
  const NutNghe(this.text, {super.key});

  @override
  State<NutNghe> createState() => _NutNgheState();
}

class _NutNgheState extends State<NutNghe> {
  bool _daBam = false;

  @override
  void dispose() {
    if (_daBam) stopSpeaking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Đọc to',
        iconSize: 30,
        icon: const Text('🔊', style: TextStyle(fontSize: 26)),
        onPressed: () {
          _daBam = true;
          speak(widget.text);
        },
      );
}

/// Nút gọi thú y (heo) / khuyến nông (cây). Chưa lưu số thì hỏi số trước.
class NutGoi extends StatelessWidget {
  final Loai loai;
  final bool khan;
  const NutGoi(this.loai, {super.key, this.khan = false});

  Future<void> _goi(BuildContext context, {bool doiSo = false}) async {
    var so = await docSoDienThoai(loai);
    if (!context.mounted) return;
    if (so.isEmpty || doiSo) {
      final moi = await _hoiSo(context, so);
      if (moi == null || !context.mounted) return;
      await luuSoDienThoai(loai, moi);
      so = await docSoDienThoai(loai);
      if (doiSo || so.isEmpty || !context.mounted) return;
    }
    if (!await moBanPhimGoi(so) && context.mounted) {
      baoNhanh(context, 'Máy này không gọi được. Số ${nguoiGiup(loai)}: $so',
          loi: true);
    }
  }

  Future<String?> _hoiSo(BuildContext context, String so) => showDialog<String>(
        context: context,
        builder: (_) => _HopSo(nguoi: nguoiGiup(loai), so: so),
      );

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton(
            onPressed: () => _goi(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: khan ? AppColors.down : AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 60),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('📞  Gọi ${nguoiGiup(loai)}${khan ? ' NGAY' : ''}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: AppFont.big, fontWeight: FontWeight.w900)),
          ),
          TextButton(
            onPressed: () => _goi(context, doiSo: true),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text('Đổi số ${nguoiGiup(loai)}',
                style: const TextStyle(
                    fontSize: AppFont.small, color: AppColors.textMuted)),
          ),
        ],
      );
}

class _HopSo extends StatefulWidget {
  final String nguoi;
  final String so;
  const _HopSo({required this.nguoi, required this.so});

  @override
  State<_HopSo> createState() => _HopSoState();
}

class _HopSoState extends State<_HopSo> {
  late final _o = TextEditingController(text: widget.so);

  @override
  void dispose() {
    _o.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: Text('Số điện thoại ${widget.nguoi}',
            style: const TextStyle(
                fontSize: AppFont.big, fontWeight: FontWeight.w900)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
              'Bác nhập một lần, sau này chỉ cần bấm là gọi. '
              'Chưa có số thì hỏi uỷ ban xã.',
              style: const TextStyle(fontSize: AppFont.body, height: 1.4)),
          const SizedBox(height: 12),
          TextField(
            controller: _o,
            autofocus: true,
            keyboardType: TextInputType.phone,
            style: const TextStyle(
                fontSize: AppFont.title, fontWeight: FontWeight.w800),
            decoration: const InputDecoration(
                border: OutlineInputBorder(), hintText: 'Số điện thoại'),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Thôi', style: TextStyle(fontSize: AppFont.body)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, _o.text),
            style:
                ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Lưu số',
                style: TextStyle(
                    fontSize: AppFont.body,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
          ),
        ],
      );
}

/// Mở một trang mới
Future<T?> moTrang<T>(BuildContext context, Widget trang) =>
    Navigator.push<T>(context, MaterialPageRoute(builder: (_) => trang));
