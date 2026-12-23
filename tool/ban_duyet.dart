// Soạn BẢN DUYỆT nội dung mục Chăm sóc cho cán bộ khuyến nông, thú y: đọc
// assets/cham_soc/cam_nang.json, ghi ra docs/CHAM_SOC_DUYET.md (in ra giấy
// hoặc gửi qua Zalo). Sửa cẩm nang xong thì chạy lại:
//
//   dart run tool/ban_duyet.dart
//
// Quên chạy lại thì test/cham_soc_test.dart báo lỗi.
import 'dart:convert';
import 'dart:io';

const _vao = 'assets/cham_soc/cam_nang.json';
const _ra = 'docs/CHAM_SOC_DUYET.md';
const _hoi = 'docs/cham_soc_can_chot.md';

void main() {
  File(_ra).writeAsStringSync(soanBanDuyet());
  stdout.writeln('Đã ghi $_ra');
}

String soanBanDuyet() => banDuyet(
      jsonDecode(File(_vao).readAsStringSync()) as Map<String, dynamic>,
      File(_hoi).readAsStringSync(),
    );

String banDuyet(Map<String, dynamic> cn, String canChot) {
  final b = StringBuffer();
  final nguon = cn['nguon'] as Map<String, dynamic>;
  final so = {for (final (i, k) in nguon.keys.indexed) k: i + 1};
  String chuNguon(Object? ids) =>
      (ids as List).map((e) => '[${so[e]}]').join(' ');
  void oDuyet() => b.writeln('\n☐ Đúng   ☐ Cần sửa: ........................'
      '........................................\n');
  void y(Object? ds) {
    for (final d in (ds as List? ?? [])) {
      b.writeln('- $d');
    }
  }

  b
    ..writeln('# Bản duyệt nội dung mục Chăm sóc')
    ..writeln()
    ..writeln('> File này do `tool/ban_duyet.dart` tự soạn từ `$_vao`, đừng '
        'sửa tay.')
    ..writeln()
    ..writeln('Bản nội dung: ${cn['version']}. Tình trạng: '
        '${(cn['duyet'] as String).isEmpty ? '**chưa duyệt**' : cn['duyet']}.')
    ..writeln()
    ..writeln('Kính nhờ anh/chị khuyến nông, thú y xem từng mục, đánh dấu '
        'Đúng hoặc ghi chỗ cần sửa. Số trong ngoặc vuông là tài liệu nguồn ở '
        'cuối bản, có ghi rõ nguồn nào chưa đọc được bản gốc.')
    ..writeln()
    ..writeln('Người duyệt: ............................  '
        'Đơn vị: ............................  Ngày: ..............')
    ..writeln()
    ..writeln(canChot.trim())
    ..writeln();

  for (final l in cn['loai'] as List) {
    final gd = {
      for (final g in l['giaiDoan'] as List) g['id']: g['ten'] as String
    };
    b
      ..writeln('# ${l['ten']}')
      ..writeln()
      ..writeln('Phạm vi: ${l['phamVi']}')
      ..writeln()
      ..writeln('## Việc cần làm')
      ..writeln();
    for (final v in l['viec'] as List) {
      final khi = <String>[
        if (v['hangNgay'] == true) 'mỗi ngày',
        if (v['thang'] != null) 'tháng ${v['thang'][0]} đến ${v['thang'][1]}',
        if (v['ngay'] != null)
          'từ ngày thứ ${v['ngay'][0]} đến ngày thứ ${v['ngay'][1]} sau khi '
              'đem về',
        if (v['sau'] != null)
          'sau việc "${(l['viec'] as List).firstWhere((x) => x['id'] == v['sau'])['ten']}" '
              '${v['cho']} ngày',
        if (v['lap'] != null) 'làm lại sau ${v['lap']} ngày',
      ];
      final tuoi = (v['giaiDoan'] as List? ?? []).map((g) => gd[g]).join(', ');
      b
        ..writeln('### ${v['ten']}')
        ..writeln()
        ..writeln('Khi nào: ${khi.isEmpty ? 'suốt giai đoạn' : khi.join(', ')}.'
            '${tuoi.isEmpty ? '' : ' Áp dụng: $tuoi.'} ${chuNguon(v['nguon'])}')
        ..writeln()
        ..writeln('- ${v['tom']}');
      y(v['cach']);
      if (v['luuY'] != null) b.writeln('- Lưu ý: ${v['luuY']}');
      oDuyet();
    }
    b
      ..writeln('## Dấu hiệu bệnh')
      ..writeln();
    for (final d in l['dauHieu'] as List) {
      b
        ..writeln('### ${d['ten']}')
        ..writeln()
        ..writeln('Mức: ${switch (d['mucDo']) {
          'khan' => '**báo ngay**',
          'som' => 'xem trong ngày',
          _ => 'tự xem kỹ',
        }}. ${chuNguon(d['nguon'])}')
        ..writeln()
        ..writeln('Việc làm ngay:');
      y(d['lamNgay']);
      for (final k in d['khaNang'] as List) {
        b.writeln('\n${k['ten']}: ${k['nhinKy']}');
        y(k['lam']);
      }
      oDuyet();
    }
    b
      ..writeln('## Trang cẩm nang')
      ..writeln();
    for (final t in l['trang'] as List) {
      b
        ..writeln('### ${t['ten']} ${chuNguon(t['nguon'])}')
        ..writeln();
      for (final m in t['muc'] as List) {
        b.writeln('${m['tieuDe']}:');
        y(m['y']);
        b.writeln();
      }
      oDuyet();
    }
  }
  b
    ..writeln('# Tài liệu nguồn')
    ..writeln();
  for (final e in nguon.entries) {
    b.writeln('${so[e.key]}. ${e.value['ten']}. <${e.value['url']}>\n'
        '   ${e.value['daDocBanGoc'] == true ? 'Đã đối chiếu với bản gốc.' : '**Chưa đọc được bản gốc**, mới dựa vào phần trích trên mạng.'}');
  }
  return b.toString().replaceAll(RegExp(r'\n{3,}'), '\n\n');
}
