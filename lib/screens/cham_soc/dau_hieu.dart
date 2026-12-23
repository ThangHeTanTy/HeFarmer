import 'package:flutter/material.dart';

import '../../services/cham_soc.dart';
import '../../theme.dart';
import '../so_cong/widgets.dart';
import 'chung.dart';
import 'hinh_ve.dart';

/// THẤY DẤU HIỆU LẠ: chọn hình giống cái bác đang nhìn thấy, không cần biết
/// tên bệnh.
class DauHieuScreen extends StatelessWidget {
  final CamNang cn;
  final Loai loai;
  const DauHieuScreen({super.key, required this.cn, required this.loai});

  @override
  Widget build(BuildContext context) {
    final nhom = <String, List<DauHieu>>{};
    for (final d in loai.dauHieu) {
      (nhom[d.nhom] ??= []).add(d);
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Thấy dấu hiệu lạ')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
        children: [
          Text('${loai.icon} Bác thấy giống hình nào nhất?',
              style: const TextStyle(
                  fontSize: AppFont.big,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary)),
          for (final e in nhom.entries) ...[
            TieuDeNho(e.key),
            // hai hình một hàng, hai ô cao bằng nhau
            for (var i = 0; i < e.value.length; i += 2)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _O(cn, loai, e.value[i])),
                      const SizedBox(width: 10),
                      Expanded(
                        child: i + 1 < e.value.length
                            ? _O(cn, loai, e.value[i + 1])
                            : const SizedBox(),
                      ),
                    ],
                  ),
                ),
              ),
          ],
          const SizedBox(height: 10),
          const Text('Không giống hình nào? Bác gọi hỏi cho chắc.',
              style: TextStyle(fontSize: AppFont.body, height: 1.4)),
          const SizedBox(height: 8),
          NutGoi(loai),
        ],
      ),
    );
  }
}

class _O extends StatelessWidget {
  final CamNang cn;
  final Loai loai;
  final DauHieu d;
  const _O(this.cn, this.loai, this.d);

  @override
  Widget build(BuildContext context) {
    final khan = d.mucDo == MucDo.khan;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
            color: khan ? AppColors.down : AppColors.border,
            width: khan ? 2 : 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            moTrang(context, DauHieuChiTiet(cn: cn, loai: loai, d: d)),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HinhDauHieu(d.hinh),
              const SizedBox(height: 8),
              Text(d.ten,
                  style: const TextStyle(
                      fontSize: AppFont.small + 1,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Một dấu hiệu: việc làm ngay ở trên cùng, các khả năng ở dưới
class DauHieuChiTiet extends StatelessWidget {
  final CamNang cn;
  final Loai loai;
  final DauHieu d;
  const DauHieuChiTiet(
      {super.key, required this.cn, required this.loai, required this.d});

  String get _docTo => [
        '${d.ten}.',
        if (d.mucDo == MucDo.khan) 'Nguy hiểm, phải báo ngay.',
        'Việc cần làm ngay.',
        ...d.lamNgay,
        for (final k in d.khaNang) ...['${k.ten}.', k.nhinKy, ...k.lam],
      ].join(' ');

  @override
  Widget build(BuildContext context) {
    final khan = d.mucDo == MucDo.khan;
    final (nhan, mau, nen) = switch (d.mucDo) {
      MucDo.khan => ('🚨 Nguy hiểm: báo ngay', AppColors.down, AppColors.downBg),
      MucDo.som => ('⚠️ Nên xem sớm trong ngày', chuVang, nenVang),
      MucDo.thuong => (
          '🔎 Xem kỹ rồi xử lý',
          AppColors.primary,
          AppColors.primaryLight
        ),
    };
    return Scaffold(
      appBar: AppBar(
          title: const Text('Phải làm gì?'), actions: [NutNghe(_docTo)]),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 40),
        children: [
          Row(children: [
            Expanded(flex: 2, child: HinhDauHieu(d.hinh)),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: Text(d.ten,
                  style: const TextStyle(
                      fontSize: AppFont.big,
                      height: 1.25,
                      fontWeight: FontWeight.w900,
                      color: AppColors.text)),
            ),
          ]),
          const SizedBox(height: 12),
          Khung(mau: nen, vien: mau, children: [
            Text(nhan,
                style: TextStyle(
                    fontSize: AppFont.big,
                    fontWeight: FontWeight.w900,
                    color: mau)),
            const SizedBox(height: 4),
            // Khẩn: nút gọi đứng TRƯỚC các bước, mở trang là thấy ngay
            if (khan) ...[
              const SizedBox(height: 6),
              NutGoi(loai, khan: true),
            ],
            CacBuoc(d.lamNgay, mau: mau),
            if (d.mucDo == MucDo.som) ...[
              const SizedBox(height: 10),
              NutGoi(loai),
            ],
          ]),
          TieuDeNho(d.khaNang.length > 1
              ? 'Có thể là bệnh gì? Nhìn kỹ thêm'
              : 'Có thể là'),
          for (final k in d.khaNang)
            Khung(children: [
              Text(k.ten,
                  style: const TextStyle(
                      fontSize: AppFont.big,
                      fontWeight: FontWeight.w900,
                      color: AppColors.text)),
              const SizedBox(height: 4),
              Text('👀 ${k.nhinKy}',
                  style: const TextStyle(
                      fontSize: AppFont.body,
                      height: 1.4,
                      color: AppColors.text)),
              CacY(k.lam),
            ]),
          if (d.mucDo == MucDo.thuong) NutGoi(loai),
          DongNguon(cn.nguonCua(d.nguon)),
          DongDuyet(cn),
        ],
      ),
    );
  }
}
