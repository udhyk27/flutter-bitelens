import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:bitelens/services/database_service.dart';

void main() {
  late Database db;
  late DatabaseHelper helper;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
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
    helper = DatabaseHelper.forTesting(db);

    final records = [
      ('Kimchi stew', '300', '2026-11-26T12:00:00.000', 1),
      ('Apple', '95', '2026-11-26T08:00:00.000', 0),
      ('Chicken soup', '420', '2026-11-25T19:00:00.000', 1),
      ('Kimchi fried rice', '510', '2026-11-24T12:00:00.000', 0),
    ];
    for (final (name, calories, createdAt, favorite) in records) {
      await db.insert('analysis_history', {
        'image_path': '',
        'food_name': name,
        'calories': calories,
        'result': '{}',
        'created_at': createdAt,
        'is_favorite': favorite,
      });
    }
  });

  tearDown(() => db.close());

  test('검색·즐겨찾기·날짜 조건을 함께 적용한다', () async {
    final rows = await helper.getAnalysisHistoryPaged(
      favoritesOnly: true,
      query: ' kimchi ',
      since: DateTime(2026, 11, 25),
    );

    expect(rows.map((row) => row['food_name']), ['Kimchi stew']);
  });

  test('페이지네이션은 최신순으로 안정적으로 나눈다', () async {
    final firstPage = await helper.getAnalysisHistoryPaged(limit: 2);
    final secondPage = await helper.getAnalysisHistoryPaged(
      limit: 2,
      offset: 2,
    );

    expect(firstPage.map((row) => row['food_name']), ['Kimchi stew', 'Apple']);
    expect(secondPage.map((row) => row['food_name']), [
      'Chicken soup',
      'Kimchi fried rice',
    ]);
    expect(await helper.getAnalysisCount(favoritesOnly: true), 2);
  });

  test('검색어의 LIKE 와일드카드는 일반 문자로 처리한다', () async {
    await db.insert('analysis_history', {
      'image_path': '',
      'food_name': '100% juice',
      'calories': '110',
      'result': '{}',
      'created_at': '2026-11-23T12:00:00.000',
      'is_favorite': 0,
    });
    await db.insert('analysis_history', {
      'image_path': '',
      'food_name': '100 fruit juice',
      'calories': '110',
      'result': '{}',
      'created_at': '2026-11-23T11:00:00.000',
      'is_favorite': 0,
    });

    final rows = await helper.getAnalysisHistoryPaged(query: '100%');

    expect(rows.map((row) => row['food_name']), ['100% juice']);
  });

  test('레거시 자연어 분석 결과도 음식명으로 검색할 수 있다', () async {
    await helper.insertAnalysis(
      imagePath: '',
      result: '음식 이름: 비빔밥\n칼로리: 650 kcal',
    );

    final rows = await helper.getAnalysisHistoryPaged(query: '비빔');

    expect(rows, hasLength(1));
    expect(rows.single['food_name'], '비빔밥');
    expect(rows.single['calories'], '650');
  });

  test('날짜별 칼로리 합계는 페이지와 무관하게 전체 기록을 합산한다', () async {
    expect(await helper.getDailyCalorieTotals(), {
      '2026-11-26': 395,
      '2026-11-25': 420,
      '2026-11-24': 510,
    });
    expect(
      await helper.getDailyCalorieTotals(favoritesOnly: true, query: 'soup'),
      {'2026-11-25': 420},
    );
  });
}
