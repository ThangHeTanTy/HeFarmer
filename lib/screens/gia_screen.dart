import 'package:flutter/material.dart';

import '../services/price_service.dart';
import '../theme.dart';
import 'price_screen.dart';

/// TAB GIÁ: gộp bốn nhóm giá (trước đây là bốn tab riêng ở thanh dưới) vào
/// một chỗ, chọn nhóm bằng hàng nút to ở trên cùng. Nhóm nào mở rồi thì giữ
/// nguyên, đổi qua đổi lại là thấy ngay.
class GiaScreen extends StatefulWidget {
  final int refreshTick;
  final VoidCallback? onDataLoaded;

  /// Dựng màn hình giá của một nhóm — chỉ đổi trong test
  final Widget Function(NhomGia nhom, int tick, VoidCallback? onLoaded)? dung;

  const GiaScreen(
      {super.key, this.refreshTick = 0, this.onDataLoaded, this.dung});

  @override
  State<GiaScreen> createState() => _GiaScreenState();
}

/// [id] cũng là khoá bộ nhớ đệm giá — giữ nguyên như bản cũ để không mất giá
/// đã lưu trong máy
enum NhomGia {
  crop('🌱', 'Nông sản', 'Giá nông sản hôm nay'),
  livestock('🐓', 'Vật nuôi', 'Giá vật nuôi hôm nay'),
  inputs('🧪', 'Vật tư', 'Giá vật tư đầu vào'),
  metals('🪙', 'Vàng bạc', 'Giá vàng, bạc hôm nay');

  final String icon;
  final String ten;
  final String tieuDe;
  const NhomGia(this.icon, this.ten, this.tieuDe);

  List<Commodity> get matHang => switch (this) {
        crop => commodities,
        livestock => livestockCommodities,
        inputs => inputCommodities,
        metals => metalsCommodities,
      };
}

class _GiaScreenState extends State<GiaScreen> {
  NhomGia _nhom = NhomGia.crop;
  final Map<NhomGia, int> _ticks = {NhomGia.crop: 0}; // nhóm đã từng mở

  @override
  void didUpdateWidget(covariant GiaScreen old) {
    super.didUpdateWidget(old);
    if (widget.refreshTick != old.refreshTick) _nhac(_nhom);
  }

  /// Nhắc nhóm này xem giá đã cũ chưa (quá 10 phút thì nó tự tải lại)
  void _nhac(NhomGia n) => _ticks[n] = (_ticks[n] ?? 0) + 1;

  void _chon(NhomGia n) => setState(() {
        _nhom = n;
        _nhac(n);
      });

  Widget _man(NhomGia n) {
    final tick = _ticks[n];
    if (tick == null) return const SizedBox.shrink();
    final xong = n == NhomGia.crop ? widget.onDataLoaded : null;
    return widget.dung?.call(n, tick, xong) ??
        PriceScreen(
          key: ValueKey(n.name),
          title: n.tieuDe,
          commodityList: n.matHang,
          cacheKey: n.name,
          onDataLoaded: xong,
          refreshTick: tick,
        );
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Container(
          color: AppColors.primaryLight,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Row(children: [
            for (final n in NhomGia.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: _NutNhom(
                      nhom: n, chon: n == _nhom, onTap: () => _chon(n)),
                ),
              ),
          ]),
        ),
        Expanded(
          child: IndexedStack(
            index: _nhom.index,
            children: [
              for (final n in NhomGia.values)
                KeyedSubtree(key: ValueKey('nhom-${n.name}'), child: _man(n)),
            ],
          ),
        ),
      ]);
}

class _NutNhom extends StatelessWidget {
  final NhomGia nhom;
  final bool chon;
  final VoidCallback onTap;
  const _NutNhom(
      {required this.nhom, required this.chon, required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: chon,
        child: Material(
          color: chon ? AppColors.primary : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.primary, width: 1.6),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
              child: Column(children: [
                Text(nhom.icon,
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(fontSize: 22)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(nhom.ten,
                      maxLines: 1,
                      style: TextStyle(
                          fontSize: AppFont.small,
                          fontWeight: FontWeight.w800,
                          color: chon ? Colors.white : AppColors.primary)),
                ),
              ]),
            ),
          ),
        ),
      );
}
