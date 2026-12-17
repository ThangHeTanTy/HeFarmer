import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'so_cong.dart';

/// KHO SỔ CÔNG — SQLite riêng (`so_cong.db`), tách khỏi lịch sử giá để sao
/// lưu / khôi phục sổ không đụng tới giá.
///
/// Sổ dính tới tiền nên mọi thao tác ghi NGAY khi bác chạm (không có nút
/// "Lưu" nào để quên bấm), và có xuất/nhập file sao lưu (JSON) để gửi qua
/// Zalo cho chính mình.

const _dinhDangSaoLuu = 'hefarmer-so-cong';
const phienBanSaoLuu = 1;

class SoCongStore {
  final Future<Database> _db;
  SoCongStore._(this._db) {
    _db.ignore(); // mở lỗi (hiếm) thì từng lệnh tự báo lỗi
  }

  static SoCongStore? _instance;
  static SoCongStore get instance =>
      _instance ??= SoCongStore._(_openDefault());

  /// Dùng trong test: sqflite_common_ffi + đường dẫn riêng
  static SoCongStore open(DatabaseFactory factory, String path) =>
      SoCongStore._(_open(factory, path));

  static Future<Database> _openDefault() async =>
      _open(databaseFactory, p.join(await getDatabasesPath(), 'so_cong.db'));

  static Future<Database> _open(DatabaseFactory factory, String path) =>
      factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (db, _) async {
            await db.execute('''
              CREATE TABLE vu (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                ten TEXT NOT NULL,
                bat_dau TEXT NOT NULL,
                don_gia INTEGER NOT NULL,
                ket_thuc TEXT
              )''');
            await db.execute('''
              CREATE TABLE nguoi (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                vu_id INTEGER NOT NULL,
                ten TEXT NOT NULL,
                don_gia INTEGER NOT NULL,
                sdt TEXT NOT NULL DEFAULT '',
                an INTEGER NOT NULL DEFAULT 0
              )''');
            await db.execute('''
              CREATE TABLE cong (
                nguoi_id INTEGER NOT NULL,
                ngay TEXT NOT NULL,
                he_so REAL NOT NULL,
                don_gia INTEGER NOT NULL,
                PRIMARY KEY (nguoi_id, ngay)
              )''');
            await db.execute('''
              CREATE TABLE khoan (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                vu_id INTEGER NOT NULL,
                ten TEXT NOT NULL,
                nguoi_id INTEGER NOT NULL,
                so_tien INTEGER NOT NULL,
                xong_ngay TEXT
              )''');
            await db.execute('''
              CREATE TABLE dua_tien (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                nguoi_id INTEGER NOT NULL,
                ngay TEXT NOT NULL,
                so_tien INTEGER NOT NULL,
                loai TEXT NOT NULL,
                ghi_chu TEXT NOT NULL DEFAULT ''
              )''');
          },
        ),
      );

  Future<void> close() async => (await _db).close();

  // ---------- Vụ ----------

  static Vu _vu(Map<String, Object?> r) => Vu(
        id: r['id'] as int,
        ten: r['ten'] as String,
        batDau: r['bat_dau'] as String,
        donGia: r['don_gia'] as int,
        ketThuc: r['ket_thuc'] as String?,
      );

  /// Vụ đang làm (mới nhất), null nếu chưa có
  Future<Vu?> vuDangLam() async {
    final r = await (await _db)
        .query('vu', where: 'ket_thuc IS NULL', orderBy: 'id DESC', limit: 1);
    return r.isEmpty ? null : _vu(r.first);
  }

  Future<Vu?> vu(int id) async {
    final r = await (await _db).query('vu', where: 'id = ?', whereArgs: [id]);
    return r.isEmpty ? null : _vu(r.first);
  }

  /// Các vụ đã kết thúc, mới -> cũ
  Future<List<Vu>> vuCu() async {
    final r = await (await _db)
        .query('vu', where: 'ket_thuc IS NOT NULL', orderBy: 'id DESC');
    return r.map(_vu).toList();
  }

  /// Bắt đầu vụ mới. [giuNguoiTu]: chép người làm (chưa ẩn) của vụ đó sang.
  Future<int> taoVu({
    required String ten,
    required int donGia,
    required String batDau,
    int? giuNguoiTu,
  }) async {
    final db = await _db;
    return db.transaction((txn) async {
      final id = await txn
          .insert('vu', {'ten': ten, 'bat_dau': batDau, 'don_gia': donGia});
      if (giuNguoiTu != null) {
        final cu = await txn.query('nguoi',
            where: 'vu_id = ? AND an = 0',
            whereArgs: [giuNguoiTu],
            orderBy: 'id');
        for (final n in cu) {
          await txn.insert('nguoi', {
            'vu_id': id,
            'ten': n['ten'],
            'don_gia': n['don_gia'],
            'sdt': n['sdt'],
          });
        }
      }
      return id;
    });
  }

  Future<void> suaVu(int id, {required String ten, required int donGia}) async {
    await (await _db).update('vu', {'ten': ten, 'don_gia': donGia},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<void> ketThucVu(int id, String ngay) async {
    await (await _db)
        .update('vu', {'ket_thuc': ngay}, where: 'id = ?', whereArgs: [id]);
  }

  // ---------- Người làm ----------

  static NguoiLam _nguoi(Map<String, Object?> r) => NguoiLam(
        id: r['id'] as int,
        vuId: r['vu_id'] as int,
        ten: r['ten'] as String,
        donGia: r['don_gia'] as int,
        sdt: r['sdt'] as String? ?? '',
        an: (r['an'] as int? ?? 0) == 1,
      );

  /// Người làm của vụ (kể cả người đã ẩn), theo thứ tự thêm vào
  Future<List<NguoiLam>> nguoiCuaVu(int vuId) async {
    final r = await (await _db)
        .query('nguoi', where: 'vu_id = ?', whereArgs: [vuId], orderBy: 'id');
    return r.map(_nguoi).toList();
  }

  Future<NguoiLam?> nguoi(int id) async {
    final r =
        await (await _db).query('nguoi', where: 'id = ?', whereArgs: [id]);
    return r.isEmpty ? null : _nguoi(r.first);
  }

  Future<int> themNguoi(int vuId,
      {required String ten, required int donGia, String sdt = ''}) async {
    return (await _db).insert(
        'nguoi', {'vu_id': vuId, 'ten': ten, 'don_gia': donGia, 'sdt': sdt});
  }

  /// Đổi tên / đơn giá / SĐT. Đơn giá mới chỉ áp cho ngày công chấm SAU đó;
  /// ngày đã chấm giữ đơn giá đã lưu.
  Future<void> suaNguoi(int id,
      {required String ten, required int donGia, String sdt = ''}) async {
    await (await _db).update(
        'nguoi', {'ten': ten, 'don_gia': donGia, 'sdt': sdt},
        where: 'id = ?', whereArgs: [id]);
  }

  /// Bỏ người khỏi danh sách. Chưa có gì trong sổ thì xoá hẳn; đã có ngày
  /// công, việc khoán hay tiền đưa thì chỉ ẩn, để tổng tiền của vụ không đổi.
  /// Trả về true nếu đã xoá hẳn.
  Future<bool> boNguoi(int id) async {
    final db = await _db;
    return db.transaction((txn) async {
      Future<bool> co(String bang) async => (await txn.query(bang,
              columns: ['nguoi_id'],
              where: 'nguoi_id = ?',
              whereArgs: [id],
              limit: 1))
          .isNotEmpty;
      if (await co('cong') || await co('khoan') || await co('dua_tien')) {
        await txn.update('nguoi', {'an': 1}, where: 'id = ?', whereArgs: [id]);
        return false;
      }
      await txn.delete('nguoi', where: 'id = ?', whereArgs: [id]);
      return true;
    });
  }

  Future<void> hienLaiNguoi(int id) async {
    await (await _db)
        .update('nguoi', {'an': 0}, where: 'id = ?', whereArgs: [id]);
  }

  // ---------- Ngày công ----------

  /// Chấm công cho 1 người 1 ngày. [heSo] null = nghỉ (xoá ngày đó).
  /// Ngày đã chấm trước đó giữ nguyên đơn giá đã lưu; ngày mới lấy đơn giá
  /// hiện tại của người đó.
  Future<void> chamCong(int nguoiId, String ngay, double? heSo) async {
    final db = await _db;
    await db.transaction((txn) async {
      if (heSo == null) {
        await txn.delete('cong',
            where: 'nguoi_id = ? AND ngay = ?', whereArgs: [nguoiId, ngay]);
        return;
      }
      final cu = await txn.query('cong',
          columns: ['don_gia'],
          where: 'nguoi_id = ? AND ngay = ?',
          whereArgs: [nguoiId, ngay]);
      int donGia;
      if (cu.isNotEmpty) {
        donGia = cu.first['don_gia'] as int;
      } else {
        final n = await txn.query('nguoi',
            columns: ['don_gia'], where: 'id = ?', whereArgs: [nguoiId]);
        if (n.isEmpty) return;
        donGia = n.first['don_gia'] as int;
      }
      await txn.insert(
        'cong',
        {'nguoi_id': nguoiId, 'ngay': ngay, 'he_so': heSo, 'don_gia': donGia},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  /// Công của cả vụ trong 1 ngày: nguoiId -> hệ số
  Future<Map<int, double>> congNgay(int vuId, String ngay) async {
    final r = await (await _db).rawQuery('''
      SELECT c.nguoi_id, c.he_so FROM cong c JOIN nguoi n ON n.id = c.nguoi_id
      WHERE n.vu_id = ? AND c.ngay = ?''', [vuId, ngay]);
    return {
      for (final x in r) x['nguoi_id'] as int: (x['he_so'] as num).toDouble()
    };
  }

  // ---------- Việc khoán ----------

  Future<int> themKhoan(int vuId,
      {required String ten, required int nguoiId, required int soTien}) async {
    return (await _db).insert('khoan',
        {'vu_id': vuId, 'ten': ten, 'nguoi_id': nguoiId, 'so_tien': soTien});
  }

  /// Đánh dấu xong ([ngay]) hoặc làm lại "đang làm" ([ngay] = null)
  Future<void> datXongKhoan(int id, String? ngay) async {
    await (await _db)
        .update('khoan', {'xong_ngay': ngay}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> xoaKhoan(int id) async {
    await (await _db).delete('khoan', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- Đưa tiền ----------

  Future<int> duaTien(int nguoiId,
      {required String ngay,
      required int soTien,
      required LoaiDuaTien loai,
      String ghiChu = ''}) async {
    return (await _db).insert('dua_tien', {
      'nguoi_id': nguoiId,
      'ngay': ngay,
      'so_tien': soTien,
      'loai': loai.name,
      'ghi_chu': ghiChu,
    });
  }

  /// Xoá một lần đưa tiền ghi nhầm
  Future<void> xoaDuaTien(int id) async {
    await (await _db).delete('dua_tien', where: 'id = ?', whereArgs: [id]);
  }

  // ---------- Tổng hợp ----------

  Future<TongVu?> tongVu(int vuId) async {
    final db = await _db;
    final v = await vu(vuId);
    if (v == null) return null;
    final nguoi = await nguoiCuaVu(vuId);
    final cong = (await db.rawQuery('''
      SELECT c.* FROM cong c JOIN nguoi n ON n.id = c.nguoi_id
      WHERE n.vu_id = ?''', [vuId])).map(_cong).toList();
    final khoan = (await db.query('khoan',
            where: 'vu_id = ?', whereArgs: [vuId], orderBy: 'id'))
        .map(_khoan)
        .toList();
    final dua = (await db.rawQuery('''
      SELECT d.* FROM dua_tien d JOIN nguoi n ON n.id = d.nguoi_id
      WHERE n.vu_id = ?''', [vuId])).map(_dua).toList();
    return tinhTongVu(v, nguoi, cong, khoan, dua);
  }

  /// Mọi việc khoán của vụ (kể cả của người đã ẩn), mới -> cũ
  Future<List<ViecKhoan>> khoanCuaVu(int vuId) async {
    final r = await (await _db).query('khoan',
        where: 'vu_id = ?', whereArgs: [vuId], orderBy: 'id DESC');
    return r.map(_khoan).toList();
  }

  static NgayCong _cong(Map<String, Object?> r) => NgayCong(
        nguoiId: r['nguoi_id'] as int,
        ngay: r['ngay'] as String,
        heSo: (r['he_so'] as num).toDouble(),
        donGia: r['don_gia'] as int,
      );

  static ViecKhoan _khoan(Map<String, Object?> r) => ViecKhoan(
        id: r['id'] as int,
        vuId: r['vu_id'] as int,
        ten: r['ten'] as String,
        nguoiId: r['nguoi_id'] as int,
        soTien: r['so_tien'] as int,
        xongNgay: r['xong_ngay'] as String?,
      );

  static DuaTien _dua(Map<String, Object?> r) => DuaTien(
        id: r['id'] as int,
        nguoiId: r['nguoi_id'] as int,
        ngay: r['ngay'] as String,
        soTien: r['so_tien'] as int,
        loai: r['loai'] == 'tra' ? LoaiDuaTien.tra : LoaiDuaTien.ung,
        ghiChu: r['ghi_chu'] as String? ?? '',
      );

  /// Sổ có gì chưa (để biết có cần nhắc sao lưu)
  Future<bool> coDuLieu() async =>
      (await (await _db).query('vu', columns: ['id'], limit: 1)).isNotEmpty;

  // ---------- Sao lưu / khôi phục ----------

  static const _bang = ['vu', 'nguoi', 'cong', 'khoan', 'dua_tien'];

  /// Các cột của từng bảng: file sao lưu chỉ được có đúng những cột này
  static const _cot = {
    'vu': {'id', 'ten', 'bat_dau', 'don_gia', 'ket_thuc'},
    'nguoi': {'id', 'vu_id', 'ten', 'don_gia', 'sdt', 'an'},
    'cong': {'nguoi_id', 'ngay', 'he_so', 'don_gia'},
    'khoan': {'id', 'vu_id', 'ten', 'nguoi_id', 'so_tien', 'xong_ngay'},
    'dua_tien': {'id', 'nguoi_id', 'ngay', 'so_tien', 'loai', 'ghi_chu'},
  };

  /// Toàn bộ sổ (mọi vụ) thành JSON để gửi đi
  Future<String> xuatSaoLuu({DateTime? luc}) async {
    final db = await _db;
    final data = <String, Object?>{
      'dinhDang': _dinhDangSaoLuu,
      'phienBan': phienBanSaoLuu,
      'taoLuc': (luc ?? DateTime.now()).toIso8601String(),
    };
    for (final b in _bang) {
      data[b] = await db.query(b);
    }
    return const JsonEncoder.withIndent(' ').convert(data);
  }

  /// Đọc file sao lưu, KHÔNG ghi gì. Sai định dạng -> ném FormatException
  /// kèm lời giải thích tiếng Việt.
  static TomTatSaoLuu docSaoLuu(String text) {
    Map<String, dynamic> j;
    try {
      j = jsonDecode(text) as Map<String, dynamic>;
    } catch (_) {
      throw const FormatException('File này không phải file sao lưu sổ công.');
    }
    if (j['dinhDang'] != _dinhDangSaoLuu) {
      throw const FormatException('File này không phải file sao lưu sổ công.');
    }
    if (j['phienBan'] is! int || (j['phienBan'] as int) > phienBanSaoLuu) {
      throw const FormatException(
          'File sao lưu của bản HeFarmer mới hơn. Bác cập nhật app rồi thử lại.');
    }
    final bang = <String, List<Map<String, Object?>>>{};
    try {
      for (final b in _bang) {
        bang[b] = [
          for (final r in (j[b] as List? ?? const []))
            Map<String, Object?>.from(r as Map)
        ];
      }
      // Chỉ đúng các cột đã biết, và từng dòng đọc được đúng kiểu
      for (final b in _bang) {
        for (final r in bang[b]!) {
          if (!_cot[b]!.containsAll(r.keys)) {
            throw const FormatException('cột lạ');
          }
        }
      }
      bang['vu']!.forEach(_vu);
      bang['nguoi']!.forEach(_nguoi);
      bang['cong']!.forEach(_cong);
      bang['khoan']!.forEach(_khoan);
      bang['dua_tien']!.forEach(_dua);
    } catch (_) {
      throw const FormatException('File sao lưu bị hỏng, không đọc được.');
    }
    return TomTatSaoLuu._(
      taoLuc: DateTime.tryParse('${j['taoLuc']}'),
      soVu: bang['vu']!.length,
      soNguoi: bang['nguoi']!.length,
      bang: bang,
    );
  }

  /// Thay TOÀN BỘ sổ trong máy bằng nội dung file sao lưu
  Future<void> khoiPhuc(TomTatSaoLuu s) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (final b in _bang) {
        await txn.delete(b);
      }
      for (final b in _bang) {
        for (final r in s.bang[b]!) {
          await txn.insert(b, r);
        }
      }
    });
  }
}

class TomTatSaoLuu {
  final DateTime? taoLuc;
  final int soVu;
  final int soNguoi;
  final Map<String, List<Map<String, Object?>>> bang;
  const TomTatSaoLuu._({
    required this.taoLuc,
    required this.soVu,
    required this.soNguoi,
    required this.bang,
  });
}
