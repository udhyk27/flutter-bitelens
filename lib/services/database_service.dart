import 'dart:io';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

import '../models/food_analysis.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  Database? _database;

  DatabaseHelper._init();

  /// 테스트에서 메모리 SQLite를 주입할 때 사용한다.
  DatabaseHelper.forTesting(Database database) : _database = database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'bitelens.db');

    return await openDatabase(
      path,
      version: 6,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE analysis_history (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            image_path TEXT NOT NULL,
            food_name TEXT,
            calories TEXT,
            result TEXT NOT NULL,
            created_at TEXT NOT NULL,
            is_favorite INTEGER NOT NULL DEFAULT 0,
            meal TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE weight_log (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            weight REAL NOT NULL,
            logged_at TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS weight_log (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              weight REAL NOT NULL,
              logged_at TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE analysis_history ADD COLUMN is_favorite INTEGER NOT NULL DEFAULT 0',
          );
        }
        if (oldVersion < 4) {
          await db.execute('ALTER TABLE analysis_history ADD COLUMN meal TEXT');
        }
        if (oldVersion < 5) {
          // food_name/calories 컬럼은 있었으나 채워지지 않았음 → 검색이 전체
          // JSON을 대상으로 동작했다. 기존 행의 result에서 값을 추출해 백필하고,
          // 이후 검색은 food_name 컬럼을 사용한다.
          final rows = await db.query(
            'analysis_history',
            columns: ['id', 'result'],
          );
          // 개별 update를 순차 실행하면 대량 기록에서 지연/ANR이 발생하므로
          // batch로 묶어 한 번에 커밋한다(onUpgrade는 이미 트랜잭션 내부).
          final batch = db.batch();
          for (final r in rows) {
            final result = r['result'] as String?;
            if (result == null) continue;
            final (foodName, calories) = _extractSummary(result);
            if (foodName == null && calories == null) continue;
            batch.update(
              'analysis_history',
              {'food_name': foodName, 'calories': calories?.toString()},
              where: 'id = ?',
              whereArgs: [r['id']],
            );
          }
          await batch.commit(noResult: true);
        }
        if (oldVersion < 6) {
          // v5까지는 JSON 형식만 음식명/칼로리 요약에 반영했다. 이전 자연어
          // 분석 결과도 FoodAnalysis의 레거시 파서를 통해 백필해 검색 가능하게 한다.
          final rows = await db.query(
            'analysis_history',
            columns: ['id', 'result'],
          );
          final batch = db.batch();
          for (final r in rows) {
            final result = r['result'] as String?;
            if (result == null) continue;
            final (foodName, calories) = _extractSummary(result);
            if (foodName == null && calories == null) continue;
            batch.update(
              'analysis_history',
              {'food_name': foodName, 'calories': calories?.toString()},
              where: 'id = ?',
              whereArgs: [r['id']],
            );
          }
          await batch.commit(noResult: true);
        }
      },
    );
  }

  /// result(JSON 또는 레거시 자연어)에서 검색·표시에 쓸 요약을 추출한다.
  (String?, int?) _extractSummary(String result) {
    final analysis = FoodAnalysis.parse(result);
    final name = analysis.foodName?.trim();
    return ((name == null || name.isEmpty) ? null : name, analysis.calories);
  }

  // ─── 이미지 파일 영구 저장 ────────────────────────────────

  /// 히스토리 이미지 저장 디렉터리 (앱 전용 문서 영역)
  Future<Directory> _imageDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(join(base.path, 'history_images'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// 임시/캐시 경로의 이미지를 앱 전용 디렉터리로 복사해 영구 보관.
  /// 복사 실패 시 원본 경로를 그대로 반환(최소한 기록은 남김).
  Future<String> _persistImage(String srcPath) async {
    try {
      final src = File(srcPath);
      if (!await src.exists()) return srcPath;
      final dir = await _imageDir();
      final ext = extension(srcPath).isNotEmpty ? extension(srcPath) : '.jpg';
      final dest = join(
        dir.path,
        '${DateTime.now().microsecondsSinceEpoch}$ext',
      );
      await src.copy(dest);
      return dest;
    } catch (_) {
      return srcPath;
    }
  }

  /// 우리가 복사한 히스토리 이미지에 한해 파일 삭제(사용자 갤러리 원본은 건드리지 않음).
  Future<void> _deleteImageFile(String? path) async {
    if (path == null) return;
    try {
      final dir = await _imageDir();
      if (!isWithin(dir.path, path)) return;
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  // ─── analysis_history ────────────────────────────────────

  Future<int> insertAnalysis({
    required String imagePath,
    required String result,
    String? meal,
  }) async {
    final db = await database;
    final persistedPath = await _persistImage(imagePath);
    final (foodName, calories) = _extractSummary(result);
    return await db.insert('analysis_history', {
      'image_path': persistedPath,
      'food_name': foodName,
      'calories': calories?.toString(),
      'result': result,
      'created_at': DateTime.now().toIso8601String(),
      'is_favorite': 0,
      'meal': meal,
    });
  }

  /// 기존 기록 갱신 — 결과(result)·끼니(meal) 중 전달된 항목만 반영.
  /// 먹은 양(배수) 변경, 수동 보정, 끼니 태그 변경에 공용으로 사용.
  Future<void> updateAnalysis(int id, {String? result, String? meal}) async {
    final values = <String, Object?>{};
    if (result != null) {
      values['result'] = result;
      // 결과가 바뀌면 검색용 요약 컬럼도 함께 갱신
      final (foodName, calories) = _extractSummary(result);
      values['food_name'] = foodName;
      values['calories'] = calories?.toString();
    }
    if (meal != null) values['meal'] = meal;
    if (values.isEmpty) return;
    final db = await database;
    await db.update(
      'analysis_history',
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 전체 기록 조회 (기존 코드 호환용)
  Future<List<Map<String, dynamic>>> getAnalysisHistory() async {
    final db = await database;
    return await db.query('analysis_history', orderBy: 'created_at DESC');
  }

  /// 하루 통계에 필요한 기록만 읽는다. 전체 기록을 메모리에 올리지 않도록
  /// 저장된 로컬 ISO 날짜 문자열의 [start, next day) 범위로 제한한다.
  Future<List<Map<String, dynamic>>> getAnalysisHistoryForDay(
    DateTime day,
  ) async {
    final db = await database;
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    return db.query(
      'analysis_history',
      where: 'created_at >= ? AND created_at < ?',
      whereArgs: [start.toIso8601String(), end.toIso8601String()],
      orderBy: 'created_at ASC',
    );
  }

  /// 페이지네이션 + 검색/필터 조회.
  /// [query]는 음식명 검색(food_name LIKE), [since]는 이 시각 이후 기록만.
  Future<List<Map<String, dynamic>>> getAnalysisHistoryPaged({
    int limit = 20,
    int offset = 0,
    bool favoritesOnly = false,
    String? query,
    DateTime? since,
  }) async {
    final db = await database;
    final (where, args) = _buildFilter(
      favoritesOnly: favoritesOnly,
      query: query,
      since: since,
    );
    return await db.query(
      'analysis_history',
      where: where,
      whereArgs: args,
      orderBy: 'created_at DESC',
      limit: limit,
      offset: offset,
    );
  }

  /// favoritesOnly/query/since 조건을 (whereClause, args)로 조립
  (String?, List<Object?>?) _buildFilter({
    required bool favoritesOnly,
    String? query,
    DateTime? since,
  }) {
    final clauses = <String>[];
    final args = <Object?>[];
    if (favoritesOnly) clauses.add('is_favorite = 1');
    final q = query?.trim() ?? '';
    if (q.isNotEmpty) {
      // 음식명 컬럼만 대상으로 검색(note·수치 등 전체 JSON 오매칭 방지)
      // LIKE의 %, _와 escape 문자 자체는 사용자가 실제로 입력한 문자로
      // 취급해야 한다. 그렇지 않으면 "100%" 검색이 "100"으로 시작하는
      // 모든 음식명을 반환한다.
      final escaped = q
          .replaceAll(r'\', r'\\')
          .replaceAll('%', r'\%')
          .replaceAll('_', r'\_');
      clauses.add("food_name LIKE ? ESCAPE '\\'");
      args.add('%$escaped%');
    }
    if (since != null) {
      clauses.add('created_at >= ?');
      args.add(since.toIso8601String());
    }
    if (clauses.isEmpty) return (null, null);
    return (clauses.join(' AND '), args);
  }

  /// 필터를 반영한 날짜별(로컬 'yyyy-MM-dd') 칼로리 합계.
  /// created_at은 로컬 시각을 timezone 없이 저장하므로 앞 10자가 로컬 날짜다.
  /// 페이지네이션과 무관하게 그날 전체 합을 반환해, 히스토리 일자 헤더가
  /// 로드된 일부만 합산하던 과소 집계 문제를 해결한다.
  Future<Map<String, int>> getDailyCalorieTotals({
    bool favoritesOnly = false,
    String? query,
    DateTime? since,
  }) async {
    final db = await database;
    final (where, args) = _buildFilter(
      favoritesOnly: favoritesOnly,
      query: query,
      since: since,
    );
    final rows = await db.rawQuery(
      'SELECT substr(created_at, 1, 10) AS d, '
      'SUM(CAST(calories AS INTEGER)) AS total '
      'FROM analysis_history'
      '${where != null ? ' WHERE $where' : ''} '
      'GROUP BY d',
      args,
    );
    final map = <String, int>{};
    for (final r in rows) {
      final d = r['d'] as String?;
      final total = (r['total'] as num?)?.toInt();
      if (d != null && total != null) map[d] = total;
    }
    return map;
  }

  /// 전체 기록 수 조회
  Future<int> getAnalysisCount({bool favoritesOnly = false}) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as c FROM analysis_history'
      '${favoritesOnly ? " WHERE is_favorite = 1" : ""}',
    );
    return (result.first['c'] as int?) ?? 0;
  }

  /// 즐겨찾기 토글
  Future<void> toggleFavorite(int id, bool isFavorite) async {
    final db = await database;
    await db.update(
      'analysis_history',
      {'is_favorite': isFavorite ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// 최근 7일치 기록 조회 (주간 차트용)
  Future<List<Map<String, dynamic>>> getWeeklyHistory() async {
    final db = await database;
    final start = DateTime.now().subtract(const Duration(days: 6));
    final startStr = DateTime(
      start.year,
      start.month,
      start.day,
    ).toIso8601String();
    return await db.query(
      'analysis_history',
      where: 'created_at >= ?',
      whereArgs: [startStr],
      orderBy: 'created_at ASC',
    );
  }

  Future<void> deleteAnalysis(int id) async {
    final db = await database;
    final rows = await db.query(
      'analysis_history',
      columns: ['image_path'],
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isNotEmpty) {
      await _deleteImageFile(rows.first['image_path'] as String?);
    }
    await db.delete('analysis_history', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearAll() async {
    final db = await database;
    final rows = await db.query('analysis_history', columns: ['image_path']);
    for (final r in rows) {
      await _deleteImageFile(r['image_path'] as String?);
    }
    await db.delete('analysis_history');
  }

  /// 분석 기록(영구 보관한 이미지 포함)과 체중 로그를 함께 삭제한다.
  /// SharedPreferences에 저장된 프로필/설정은 호출자가 별도로 초기화한다.
  Future<void> clearAllUserData() async {
    await clearAll();
    await clearWeightLog();
  }

  // ─── weight_log ──────────────────────────────────────────

  Future<int> insertWeight(double weight) async {
    final db = await database;
    return await db.insert('weight_log', {
      'weight': weight,
      'logged_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getWeightLog() async {
    final db = await database;
    return await db.query('weight_log', orderBy: 'logged_at ASC');
  }

  Future<void> deleteWeight(int id) async {
    final db = await database;
    await db.delete('weight_log', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearWeightLog() async {
    final db = await database;
    await db.delete('weight_log');
  }
}
