import 'package:flutter/material.dart';

import '../../services/cham_soc.dart';
import '../../theme.dart';
import '../so_cong/widgets.dart';
import 'chung.dart';
import 'dau_hieu.dart';

/// CẨM NANG của một cây / con: các giai đoạn + vài trang ngắn
class CamNangScreen extends StatelessWidget {
  final CamNang cn;
  final Loai loai;
  final String? dangO; // giai đoạn vườn của bác đang ở
  const CamNangScreen(
      {super.key, required this.cn, required this.loai, this.dangO});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('Cẩm nang ${loai.ten.toLowerCase()}')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
          children: [
            Text(loai.phamVi,
                style: const TextStyle(
                    fontSize: AppFont.small,
                    height: 1.35,
                    color: AppColors.textMuted)),
            const SizedBox(height: 12),
            for (final t in loai.trang)
              _NutTrang(t.icon, t.ten,
                  () => moTrang(context, _Trang(cn: cn, t: t))),
            _NutTrang('👀', 'Thấy dấu hiệu lạ',
                () => moTrang(context, DauHieuScreen(cn: cn, loai: loai))),
            const TieuDeNho('Các giai đoạn'),
            for (final g in loai.giaiDoan)
              Khung(
                mau: g.id == dangO ? AppColors.primaryLight : AppColors.card,
                vien: g.id == dangO ? AppColors.primary : AppColors.border,
                children: [
                  Text(g.id == dangO ? '${g.ten} (của bác)' : g.ten,
                      style: const TextStyle(
                          fontSize: AppFont.big,
                          fontWeight: FontWeight.w900,
                          color: AppColors.text)),
                  const SizedBox(height: 4),
                  Text(g.moTa,
                      style: const TextStyle(
                          fontSize: AppFont.body, height: 1.4)),
                ],
              ),
            DongDuyet(cn),
          ],
        ),
      );
}

class _NutTrang extends StatelessWidget {
  final String icon;
  final String ten;
  final VoidCallback onTap;
  const _NutTrang(this.icon, this.ten, this.onTap);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.primary, width: 1.6),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(children: [
                Text(icon, style: const TextStyle(fontSize: 26)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(ten,
                      style: const TextStyle(
                          fontSize: AppFont.big,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text)),
                ),
                const Icon(Icons.chevron_right,
                    size: 30, color: AppColors.primary),
              ]),
            ),
          ),
        ),
      );
}

class _Trang extends StatelessWidget {
  final CamNang cn;
  final TrangCamNang t;
  const _Trang({required this.cn, required this.t});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(t.ten), actions: [
          NutNghe([
            for (final m in t.muc) ...['${m.tieuDe}.', ...m.y],
          ].join(' ')),
        ]),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
          children: [
            for (final m in t.muc)
              Khung(children: [
                Text(m.tieuDe,
                    style: const TextStyle(
                        fontSize: AppFont.big,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary)),
                const SizedBox(height: 4),
                CacY(m.y),
              ]),
            DongNguon(cn.nguonCua(t.nguon)),
            DongDuyet(cn),
          ],
        ),
      );
}
