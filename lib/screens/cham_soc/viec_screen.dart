import 'package:flutter/material.dart';

import '../../services/cham_soc.dart';
import '../../theme.dart';
import '../so_cong/widgets.dart';
import 'chung.dart';
import 'dau_hieu.dart';

String ngayThang(DateTime d) => '${d.day}/${d.month}';

/// Chi tiết một việc. Trả về true nếu bác bấm "Đã làm xong".
class ViecScreen extends StatelessWidget {
  final CamNang cn;
  final Loai loai;
  final Vuon vuon;
  final Viec viec;
  final TrangThai? trangThai; // null: việc mỗi ngày
  final LoiThoiTiet? thoiTiet;
  const ViecScreen({
    super.key,
    required this.cn,
    required this.loai,
    required this.vuon,
    required this.viec,
    this.trangThai,
    this.thoiTiet,
  });

  @override
  Widget build(BuildContext context) {
    final daLam = vuon.xong[viec.id] ?? const <DateTime>[];
    return Scaffold(
      appBar: AppBar(title: Text(viec.ten), actions: [
        NutNghe([
          '${viec.ten}. ${viec.tom}',
          if (thoiTiet != null) thoiTiet!.cau,
          ...viec.cach,
          if (viec.luuY != null) 'Lưu ý. ${viec.luuY}',
        ].join(' ')),
      ]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
        children: [
          Text('${viec.icon} ${viec.ten}',
              style: const TextStyle(
                  fontSize: AppFont.title,
                  height: 1.25,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary)),
          const SizedBox(height: 6),
          Text(viec.tom,
              style: const TextStyle(fontSize: AppFont.big, height: 1.35)),
          const SizedBox(height: 12),
          if (thoiTiet != null) ...[
            DongThoiTiet(thoiTiet!),
            const SizedBox(height: 12),
          ],
          if (viec.cach.isNotEmpty)
            Khung(children: [
              const Text('Cách làm',
                  style: TextStyle(
                      fontSize: AppFont.big, fontWeight: FontWeight.w900)),
              CacBuoc(viec.cach),
            ]),
          if (viec.luuY != null)
            Khung(mau: nenVang, vien: chuVang, children: [
              Text('⚠️ ${viec.luuY}',
                  style: const TextStyle(
                      fontSize: AppFont.body,
                      height: 1.4,
                      fontWeight: FontWeight.w600,
                      color: chuVang)),
            ]),
          for (final id in viec.dauHieu)
            if (loai.timDauHieu(id) case final d?)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: NutVien('👀 ${d.ten}',
                    onPressed: () => moTrang(
                        context, DauHieuChiTiet(cn: cn, loai: loai, d: d))),
              ),
          if (trangThai == TrangThai.canLam) ...[
            const SizedBox(height: 4),
            NutChinh('Đã làm xong',
                icon: Icons.check, onPressed: () => Navigator.pop(context, true)),
          ],
          if (daLam.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                  'Đã làm: ${daLam.reversed.take(6).map(ngayThang).join(', ')}',
                  style: const TextStyle(
                      fontSize: AppFont.body, color: AppColors.textMuted)),
            ),
          const SizedBox(height: 6),
          DongNguon(cn.nguonCua(viec.nguon)),
          DongDuyet(cn),
        ],
      ),
    );
  }
}

/// "Hôm nay mưa nhiều, dễ trôi phân. Bác chờ thứ Năm."
class DongThoiTiet extends StatelessWidget {
  final LoiThoiTiet loi;
  const DongThoiTiet(this.loi, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: loi.nenLam ? AppColors.upBg : AppColors.buyBg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text('${loi.nenLam ? '☀️' : '🌧️'} ${loi.cau}',
            style: TextStyle(
                fontSize: AppFont.small + 1,
                height: 1.35,
                fontWeight: FontWeight.w700,
                color: loi.nenLam ? AppColors.up : AppColors.buy)),
      );
}
