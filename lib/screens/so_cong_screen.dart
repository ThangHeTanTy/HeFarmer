import 'package:flutter/material.dart';

import '../services/price_service.dart';
import '../services/so_cong.dart';
import '../services/so_cong_store.dart';
import '../theme.dart';
import 'so_cong/cham_cong.dart';
import 'so_cong/dua_tien.dart';
import 'so_cong/nguoi_lam.dart';
import 'so_cong/sao_luu.dart';
import 'so_cong/viec_khoan.dart';
import 'so_cong/widgets.dart';

/// TAB SỔ CÔNG — chỉ hiện khi bác bật "Sổ công" trong mục Tôi.
/// Chưa có vụ nào thì mời bắt đầu vụ; có rồi thì hiện tổng tiền và người làm.
class SoCongScreen extends StatefulWidget {
  final int refreshTick;
  final SoCongStore? store; // chỉ đổi trong test
  const SoCongScreen({super.key, this.refreshTick = 0, this.store});

  @override
  State<SoCongScreen> createState() => _SoCongScreenState();
}

class _SoCongScreenState extends State<SoCongScreen> {
  SoCongStore get _store => widget.store ?? SoCongStore.instance;
  bool _dangTai = true;
  TongVu? _tong;
  Vu? _vuTruoc; // vụ vừa kết thúc gần nhất (để giữ người làm khi mở vụ mới)
  int _daChamHomNay = 0;
  TinhTrangSaoLuu? _saoLuu;

  @override
  void initState() {
    super.initState();
    _tai();
  }

  @override
  void didUpdateWidget(covariant SoCongScreen old) {
    super.didUpdateWidget(old);
    if (old.refreshTick != widget.refreshTick) _tai();
  }

  Future<void> _tai() async {
    try {
      final vu = await _store.vuDangLam();
      TongVu? tong;
      var daCham = 0;
      Vu? vuTruoc;
      if (vu != null) {
        tong = await _store.tongVu(vu.id);
        daCham = (await _store.congNgay(vu.id, todayKey())).length;
      } else {
        final cu = await _store.vuCu();
        vuTruoc = cu.isEmpty ? null : cu.first;
      }
      final sl = await docTinhTrangSaoLuu(_store);
      if (!mounted) return;
      setState(() {
        _tong = tong;
        _vuTruoc = vuTruoc;
        _daChamHomNay = daCham;
        _saoLuu = sl;
        _dangTai = false;
      });
    } catch (_) {
      if (mounted) setState(() => _dangTai = false);
    }
  }

  Future<void> _mo(Widget man) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => man));
    _tai();
  }

  Future<void> _themNguoi() async {
    final vu = _tong!.vu;
    final kq = await hopThoaiNguoi(context,
        tieuDe: 'Thêm người làm', donGia: vu.donGia);
    if (kq == null) return;
    await _store.themNguoi(vu.id, ten: kq.ten, donGia: kq.donGia, sdt: kq.sdt);
    _tai();
  }

  Future<void> _menu(String chon) async {
    final tong = _tong!;
    switch (chon) {
      case 'sua':
        await _suaVu(tong.vu);
      case 'saoluu':
        await guiSaoLuu(context, _store);
      case 'vucu':
        await _mo(DanhSachVuCu(store: _store));
      case 'ketthuc':
        final con = tong.conLai;
        final ok = await hoiLai(
          context,
          tieuDe: 'Kết thúc ${tong.vu.ten}?',
          noiDung:
              '${con > 0 ? 'Vẫn còn ${tien(con)} chưa trả hết. ' : 'Đã trả hết tiền công. '}Vụ này sẽ chuyển vào mục "Vụ cũ", vẫn mở xem lại được.',
          dongY: 'Kết thúc vụ',
        );
        if (!ok) return;
        await _store.ketThucVu(tong.vu.id, todayKey());
        if (!mounted) return;
        // Hết vụ là lúc nên sao lưu nhất
        if (await hoiLai(context,
            tieuDe: 'Sao lưu sổ luôn nhé?',
            noiDung:
                'Gửi file sổ cho chính mình qua Zalo hoặc Drive để giữ lại.',
            dongY: 'Gửi file sao lưu')) {
          if (mounted) await guiSaoLuu(context, _store);
        }
        _tai();
    }
  }

  Future<void> _suaVu(Vu vu) async {
    final tenCtl = TextEditingController(text: vu.ten);
    final giaCtl = TextEditingController(text: formatVnd(vu.donGia));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sửa vụ',
            style:
                TextStyle(fontSize: AppFont.big, fontWeight: FontWeight.w900)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
              controller: tenCtl,
              style: const TextStyle(fontSize: AppFont.body),
              decoration: InputDecoration(
                labelText: 'Tên vụ',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 14),
            OTien(nhan: 'Giá ngày công chung', controller: giaCtl),
            const Text(
                'Giá chung chỉ là giá gợi ý khi thêm người mới. Giá riêng của '
                'từng người sửa trong trang của người đó.',
                style: TextStyle(
                    fontSize: AppFont.small - 1, color: AppColors.textMuted)),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child:
                  const Text('Thôi', style: TextStyle(fontSize: AppFont.body))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Lưu',
                style: TextStyle(
                    fontSize: AppFont.body,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
          ),
        ],
      ),
    );
    final ten = tenCtl.text.trim();
    final gia = docSoTien(giaCtl.text);
    tenCtl.dispose();
    giaCtl.dispose();
    if (ok == true && ten.isNotEmpty && gia != null) {
      await _store.suaVu(vu.id, ten: ten, donGia: gia);
      _tai();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_dangTai) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }
    final tong = _tong;
    if (tong == null) {
      return TaoVu(store: _store, vuTruoc: _vuTruoc, onXong: _tai);
    }
    final vu = tong.vu;
    final sl = _saoLuu;
    return RefreshIndicator(
      onRefresh: _tai,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(vu.ten,
                        style: const TextStyle(
                            fontSize: AppFont.title,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primary)),
                    Text(
                        'Từ ${ngayThang(vu.batDau)} · giá chung ${tien(vu.donGia)}/công',
                        style: const TextStyle(
                            fontSize: AppFont.small,
                            color: AppColors.textMuted)),
                  ]),
            ),
            PopupMenuButton<String>(
              tooltip: 'Thêm: sửa vụ, sao lưu, vụ cũ, kết thúc vụ',
              icon: const Icon(Icons.more_vert, size: 30),
              onSelected: _menu,
              itemBuilder: (_) => const [
                PopupMenuItem(
                    value: 'sua',
                    child: _MucMenu(Icons.edit, 'Sửa tên, giá chung')),
                PopupMenuItem(
                    value: 'saoluu',
                    child: _MucMenu(Icons.upload, 'Sao lưu sổ')),
                PopupMenuItem(
                    value: 'vucu', child: _MucMenu(Icons.history, 'Vụ cũ')),
                PopupMenuItem(
                    value: 'ketthuc',
                    child: _MucMenu(Icons.flag, 'Kết thúc vụ')),
              ],
            ),
          ]),
          if (sl != null && sl.canNhac) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
              decoration: BoxDecoration(
                  color: AppColors.sellBg,
                  borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                const Icon(Icons.warning_amber_rounded, color: AppColors.sell),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(loiNhacSaoLuu(sl),
                      style: const TextStyle(
                          fontSize: AppFont.small,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF6B3700))),
                ),
                TextButton(
                  onPressed: () async {
                    await guiSaoLuu(context, _store);
                    _tai();
                  },
                  style: TextButton.styleFrom(
                      backgroundColor: AppColors.sell,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 44)),
                  child: const Text('Sao lưu',
                      style: TextStyle(
                          fontSize: AppFont.small,
                          fontWeight: FontWeight.w800)),
                ),
              ]),
            ),
          ],
          const SizedBox(height: 12),
          Material(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _mo(ChamCongScreen(vu: vu, store: _store)),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                child: Row(children: [
                  const Icon(Icons.event_available,
                      color: Colors.white, size: 34),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Chấm công hôm nay',
                              style: TextStyle(
                                  fontSize: AppFont.big,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white)),
                          Text(
                              '${thuNgay(todayKey())} · '
                              '${_daChamHomNay == 0 ? 'chưa chấm ai' : 'đã chấm $_daChamHomNay người'}',
                              style: const TextStyle(
                                  fontSize: AppFont.small,
                                  color: Colors.white)),
                        ]),
                  ),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
                child: _NutNho(
                    Icons.payments_outlined,
                    'Đưa tiền',
                    tong.nguoi.isEmpty
                        ? null
                        : () => _mo(DuaTienScreen(vu: vu, store: _store)))),
            const SizedBox(width: 8),
            Expanded(
                child: _NutNho(Icons.assignment_outlined, 'Việc khoán',
                    () => _mo(ViecKhoanScreen(vu: vu, store: _store)))),
            const SizedBox(width: 8),
            Expanded(
                child: _NutNho(Icons.person_add_alt, 'Thêm người', _themNguoi)),
          ]),
          const SizedBox(height: 12),
          BangTongVu(tong: tong),
          TieuDeNho('Người làm · còn phải trả'),
          if (tong.nguoi.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                  'Chưa có ai. Bấm "Thêm người" để ghi người làm vụ này.',
                  style: TextStyle(
                      fontSize: AppFont.body, color: AppColors.textMuted)),
            ),
          ...tong.nguoi.map((t) => DongNguoi(
                tong: t,
                onTap: () => _mo(
                    NguoiLamScreen(vu: vu, nguoiId: t.nguoi.id, store: _store)),
              )),
          const SizedBox(height: 14),
          const Text('Sổ để bác tự theo dõi, không phải chứng từ.',
              style: TextStyle(
                  fontSize: AppFont.small - 1, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _MucMenu extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MucMenu(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, size: 24, color: AppColors.text),
        const SizedBox(width: 12),
        Text(text, style: const TextStyle(fontSize: AppFont.body)),
      ]);
}

class _NutNho extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _NutNho(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    final mau = onTap == null ? AppColors.border : AppColors.primary;
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        side: BorderSide(color: mau, width: 2),
        foregroundColor: AppColors.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Column(children: [
        Icon(icon, size: 26),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label,
              maxLines: 1,
              style: const TextStyle(
                  fontSize: AppFont.small, fontWeight: FontWeight.w800)),
        ),
      ]),
    );
  }
}

/// Thẻ ba con số: tổng tiền công, đã đưa, còn phải trả
class BangTongVu extends StatelessWidget {
  final TongVu tong;
  const BangTongVu({super.key, required this.tong});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(children: [
        DongTien('Tổng tiền công', tien(tong.tong)),
        const Divider(height: 1, color: AppColors.border),
        DongTien('Đã đưa (ứng, trả)', tien(tong.daDua)),
        const Divider(height: 1, color: AppColors.border),
        DongTien('Còn phải trả', tien(tong.conLai),
            dam: true, mau: mauCanTra, co: AppFont.big + 2),
      ]),
    );
  }
}

/// Một dòng người làm: tên, số công, số tiền còn phải trả
class DongNguoi extends StatelessWidget {
  final TongNguoi tong;
  final VoidCallback onTap;
  const DongNguoi({super.key, required this.tong, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final n = tong.nguoi;
    final phu = [
      '${formatSoCong(tong.soCong)} công',
      if (tong.khoanXong.isNotEmpty) '${tong.khoanXong.length} việc khoán',
      if (n.an) 'đã ẩn',
    ].join(' · ');
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border))),
        child: Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(n.ten,
                  style: const TextStyle(
                      fontSize: AppFont.body, fontWeight: FontWeight.w700)),
              Text(phu,
                  style: const TextStyle(
                      fontSize: AppFont.small - 1, color: AppColors.textMuted)),
            ]),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(formatVnd(tong.conLai),
                    maxLines: 1,
                    style: const TextStyle(
                        fontSize: AppFont.body,
                        fontWeight: FontWeight.w900,
                        color: mauCanTra)),
              ),
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.textMuted),
        ]),
      ),
    );
  }
}

/// Chưa có vụ nào đang làm: mời bắt đầu vụ
class TaoVu extends StatefulWidget {
  final SoCongStore store;
  final Vu? vuTruoc;
  final VoidCallback onXong;
  const TaoVu(
      {super.key, required this.store, this.vuTruoc, required this.onXong});

  @override
  State<TaoVu> createState() => _TaoVuState();
}

class _TaoVuState extends State<TaoVu> {
  final _ten = TextEditingController();
  late final _gia = TextEditingController(
      text: widget.vuTruoc == null ? '' : formatVnd(widget.vuTruoc!.donGia));
  bool _giuNguoi = true;
  String? _loi;

  @override
  void dispose() {
    _ten.dispose();
    _gia.dispose();
    super.dispose();
  }

  Future<void> _batDau() async {
    final ten = _ten.text.trim();
    final gia = docSoTien(_gia.text);
    if (ten.isEmpty) {
      return setState(
          () => _loi = 'Bác đặt tên cho vụ, ví dụ "Vụ cà phê 2026".');
    }
    if (gia == null) {
      return setState(() => _loi = 'Bác nhập giá một ngày công.');
    }
    await widget.store.taoVu(
      ten: ten,
      donGia: gia,
      batDau: todayKey(),
      giuNguoiTu:
          widget.vuTruoc != null && _giuNguoi ? widget.vuTruoc!.id : null,
    );
    widget.onXong();
  }

  @override
  Widget build(BuildContext context) {
    final truoc = widget.vuTruoc;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      children: [
        const Icon(Icons.menu_book, size: 56, color: AppColors.primary),
        const SizedBox(height: 8),
        Text(truoc == null ? 'Sổ công' : 'Bắt đầu vụ mới',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontSize: AppFont.title,
                fontWeight: FontWeight.w900,
                color: AppColors.primary)),
        const SizedBox(height: 6),
        const Text(
          'Ghi ngày công, việc khoán, tiền ứng của người làm thuê trong vụ mùa. '
          'Cuối vụ app tính sẵn còn phải trả mỗi người bao nhiêu.',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: AppFont.body, color: AppColors.textMuted, height: 1.4),
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _ten,
          textCapitalization: TextCapitalization.sentences,
          style: const TextStyle(fontSize: AppFont.big),
          decoration: InputDecoration(
            labelText: 'Tên vụ',
            hintText: 'Ví dụ: Vụ cà phê 2026',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 14),
        OTien(nhan: 'Giá một ngày công', controller: _gia),
        if (truoc != null)
          CheckboxListTile(
            value: _giuNguoi,
            onChanged: (v) => setState(() => _giuNguoi = v ?? true),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text('Giữ danh sách người làm của ${truoc.ten}',
                style: const TextStyle(fontSize: AppFont.body)),
          ),
        if (_loi != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_loi!,
                style: const TextStyle(
                    fontSize: AppFont.body, color: AppColors.down)),
          ),
        const SizedBox(height: 16),
        NutChinh('Bắt đầu vụ', icon: Icons.play_arrow, onPressed: _batDau),
        const SizedBox(height: 24),
        if (truoc != null)
          NutVien('Xem vụ cũ', icon: Icons.history, onPressed: () async {
            await Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => DanhSachVuCu(store: widget.store)));
          }),
        if (truoc == null) ...[
          const Text('Đổi máy mới và có file sao lưu sổ?',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: AppFont.small, color: AppColors.textMuted)),
          const SizedBox(height: 6),
          NutVien('Khôi phục từ file', icon: Icons.restore,
              onPressed: () async {
            if (await khoiPhucTuFile(context, widget.store)) widget.onXong();
          }),
        ],
      ],
    );
  }
}

/// Danh sách vụ đã kết thúc
class DanhSachVuCu extends StatelessWidget {
  final SoCongStore store;
  const DanhSachVuCu({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Vụ cũ')),
      body: FutureBuilder<List<Vu>>(
        future: store.vuCu(),
        builder: (context, snap) {
          final ds = snap.data;
          if (ds == null) {
            return const Center(
                child: CircularProgressIndicator(color: AppColors.primary));
          }
          if (ds.isEmpty) {
            return const Center(
              child: Text('Chưa có vụ nào kết thúc.',
                  style: TextStyle(
                      fontSize: AppFont.body, color: AppColors.textMuted)),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final v in ds)
                Card(
                  color: AppColors.card,
                  child: ListTile(
                    minVerticalPadding: 12,
                    title: Text(v.ten,
                        style: const TextStyle(
                            fontSize: AppFont.body,
                            fontWeight: FontWeight.w700)),
                    subtitle: Text(
                        '${ngayDayDu(v.batDau)} – ${ngayDayDu(v.ketThuc!)}',
                        style: const TextStyle(fontSize: AppFont.small)),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => XemVuCu(vu: v, store: store))),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Xem lại một vụ đã kết thúc (chỉ xem; mở người làm vẫn gửi được phiếu)
class XemVuCu extends StatelessWidget {
  final Vu vu;
  final SoCongStore store;
  const XemVuCu({super.key, required this.vu, required this.store});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(vu.ten)),
      body: FutureBuilder<TongVu?>(
        future: store.tongVu(vu.id),
        builder: (context, snap) {
          final tong = snap.data;
          if (tong == null) {
            return const Center(
                child: CircularProgressIndicator(color: AppColors.primary));
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
            children: [
              Text('${ngayDayDu(vu.batDau)} – ${ngayDayDu(vu.ketThuc!)}',
                  style: const TextStyle(
                      fontSize: AppFont.small, color: AppColors.textMuted)),
              const SizedBox(height: 10),
              BangTongVu(tong: tong),
              TieuDeNho('Người làm · còn phải trả'),
              ...tong.nguoi.map((t) => DongNguoi(
                    tong: t,
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => NguoiLamScreen(
                                vu: vu,
                                nguoiId: t.nguoi.id,
                                store: store,
                                chiXem: true))),
                  )),
            ],
          );
        },
      ),
    );
  }
}
