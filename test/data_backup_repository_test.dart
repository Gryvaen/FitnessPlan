import 'package:diet/data/repositories/water_repository.dart';
import 'package:diet/data/repositories/meal_repository.dart';
import 'package:diet/domain/temporary_food_draft.dart';
import 'package:diet/domain/models.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:diet/data/db.dart';
import 'package:diet/data/repositories/data_backup_repository.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Points `getApplicationDocumentsDirectory()`/`getTemporaryDirectory()` at
/// real temp-directory paths so [DataBackupRepository] — which does real
/// file IO (checkpoint, read, close+replace+rename) — can be exercised
/// end-to-end without a device/emulator.
class _FakePathProvider extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  _FakePathProvider(this._docsPath, this._tempPath);

  final String _docsPath;
  final String _tempPath;

  @override
  Future<String?> getApplicationDocumentsPath() async => _docsPath;

  @override
  Future<String?> getTemporaryPath() async => _tempPath;
}

void main() {
  late Directory root;
  late File dbFile;
  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('fp_backup_test_');
    final docsDir = Directory(p.join(root.path, 'docs'))..createSync();
    Directory(p.join(root.path, 'cache')).createSync();
    PathProviderPlatform.instance = _FakePathProvider(
      docsDir.path,
      p.join(root.path, 'cache'),
    );

    dbFile = File(p.join(docsDir.path, DataBackupRepository.dbFileName));
    db = AppDatabase.forTesting(NativeDatabase(dbFile));

    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  tearDown(() async {
    try {
      await db.close();
    } catch (_) {
      // Already closed by importFromBytes in some tests.
    }
    await root.delete(recursive: true);
  });

  test(
    'calorie-only meal survives backup restore without invented grams',
    () async {
      await MealRepository(db).addTemporary(
        date: DateTime.now(),
        mealType: MealType.lunch,
        grams: 0,
        draft: const TemporaryFoodDraft(
          name: '一次热量',
          input: TemporaryFoodInput.caloriesOnly,
          nutrition: MacroIntake(calories: 500),
        ),
      );
      final repo = DataBackupRepository(db, prefs);
      final payload = await repo.buildBackup();
      await repo.importFromBytes(payload.bytes);
      final restored = AppDatabase.forTesting(NativeDatabase(dbFile));
      addTearDown(restored.close);
      final entry = (await restored.select(restored.mealEntries).get()).single;
      expect(entry.caloriesOnly, isTrue);
      expect(entry.grams, 0);
      expect(entry.calories, 500);
      expect(
        (await restored.select(restored.foodItems).get()).single.isTemporary,
        isTrue,
      );
    },
  );

  test('beverage water snapshots survive backup and restore', () async {
    final day = DateTime.now();
    final id = await db
        .into(db.foodItems)
        .insert(
          FoodItemsCompanion.insert(
            name: '水',
            category: '饮料',
            kcalPer100: 0,
            proteinPer100: 0,
            carbPer100: 0,
            fatPer100: 0,
            waterMlPer100: const Value(100),
          ),
        );
    final food = await (db.select(
      db.foodItems,
    )..where((f) => f.id.equals(id))).getSingle();
    await MealRepository(
      db,
    ).add(date: day, mealType: MealType.lunch, food: food, grams: 300);
    await WaterRepository(db, prefs).addMl(day, 250);
    final backup = DataBackupRepository(db, prefs);
    final payload = await backup.buildBackup();
    await backup.importFromBytes(payload.bytes);
    final restored = AppDatabase.forTesting(NativeDatabase(dbFile));
    addTearDown(restored.close);
    expect(
      (await restored.select(restored.mealEntries).get()).single.waterMl,
      300,
    );
    expect(
      (await restored.select(restored.foodItems).get()).single.waterMlPer100,
      100,
    );
    expect(await WaterRepository(restored, prefs).totalMlForDay(day), 550);
  });

  test('buildBackup output is gzip-compressed', () async {
    final repo = DataBackupRepository(db, prefs);
    final payload = await repo.buildBackup();

    expect(payload.fileName, endsWith('.json.gz'));
    // gzip magic header — confirms this isn't plain JSON (which would
    // start with '{', 0x7B).
    expect(payload.bytes.length, greaterThan(2));
    expect(payload.bytes[0], 0x1f);
    expect(payload.bytes[1], 0x8b);
  });

  test(
    'export then import round-trips DB rows and SharedPreferences',
    () async {
      await db
          .into(db.weightLogs)
          .insert(
            WeightLogsCompanion.insert(
              date: DateTime(2026, 1, 1),
              weightKg: 70.5,
            ),
          );
      await prefs.setString('theme_id', 'forest');

      final repo = DataBackupRepository(db, prefs);
      final payload = await repo.buildBackup();

      // Mutate state after the backup so a successful import is observable.
      await db
          .into(db.weightLogs)
          .insert(
            WeightLogsCompanion.insert(
              date: DateTime(2026, 2, 2),
              weightKg: 999,
            ),
          );
      await prefs.setString('theme_id', 'graphite');

      await repo.importFromBytes(payload.bytes);

      final restored = AppDatabase.forTesting(NativeDatabase(dbFile));
      addTearDown(restored.close);
      final rows = await restored.select(restored.weightLogs).get();
      expect(rows, hasLength(1));
      expect(rows.single.weightKg, 70.5);
      expect(prefs.getString('theme_id'), 'forest');
    },
  );

  test(
    'a legacy (pre-gzip) plain-JSON backup still imports correctly',
    () async {
      await db
          .into(db.weightLogs)
          .insert(
            WeightLogsCompanion.insert(
              date: DateTime(2026, 3, 3),
              weightKg: 55.5,
            ),
          );
      await prefs.setString('theme_id', 'sunrise');

      final repo = DataBackupRepository(db, prefs);
      final compressed = await repo.buildBackup();
      // Simulate a backup exported before gzip support: same JSON content,
      // just not gzip-wrapped — exercises importFromBytes' fallback branch.
      final legacyBytes = Uint8List.fromList(gzip.decode(compressed.bytes));
      expect(utf8.decode(legacyBytes).startsWith('{'), isTrue);

      await db
          .into(db.weightLogs)
          .insert(
            WeightLogsCompanion.insert(date: DateTime(2026, 4, 4), weightKg: 1),
          );
      await prefs.setString('theme_id', 'midnight');

      await repo.importFromBytes(legacyBytes);

      final restored = AppDatabase.forTesting(NativeDatabase(dbFile));
      addTearDown(restored.close);
      final rows = await restored.select(restored.weightLogs).get();
      expect(rows, hasLength(1));
      expect(rows.single.weightKg, 55.5);
      expect(prefs.getString('theme_id'), 'sunrise');
    },
  );

  test(
    'garbage bytes are rejected as invalid, not silently accepted',
    () async {
      final repo = DataBackupRepository(db, prefs);
      await expectLater(
        repo.importFromBytes(Uint8List.fromList(utf8.encode('not a backup'))),
        throwsA(isA<FormatException>()),
      );
    },
  );

  group('database checks run before the live database is replaced', () {
    /// Rewrites [backup]'s embedded database bytes with [edit].
    Uint8List rewriteDb(Uint8List backup, void Function(Uint8List db) edit) {
      final map =
          jsonDecode(utf8.decode(gzip.decode(backup))) as Map<String, dynamic>;
      final dbBytes = base64Decode(map['databaseBase64'] as String);
      edit(dbBytes);
      map['databaseBase64'] = base64Encode(dbBytes);
      return Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(map))));
    }

    Future<void> expectLiveDataKept() async {
      final rows = await db.select(db.weightLogs).get();
      expect(rows.single.weightKg, 70.5);
      expect(prefs.getString('theme_id'), 'forest');
    }

    setUp(() async {
      await db
          .into(db.weightLogs)
          .insert(
            WeightLogsCompanion.insert(
              date: DateTime(2026, 1, 1),
              weightKg: 70.5,
            ),
          );
      await prefs.setString('theme_id', 'forest');
    });

    test('a backup from a newer schema is refused', () async {
      final repo = DataBackupRepository(db, prefs);
      final payload = await repo.buildBackup();
      final newer = rewriteDb(payload.bytes, (bytes) {
        ByteData.sublistView(
          bytes,
          60,
          64,
        ).setUint32(0, AppDatabase.currentSchemaVersion + 1);
      });

      await expectLater(
        repo.importFromBytes(newer),
        throwsA(
          isA<BackupTooNewException>().having(
            (e) => e.backupVersion,
            'backupVersion',
            AppDatabase.currentSchemaVersion + 1,
          ),
        ),
      );
      await expectLiveDataKept();
    });

    test('an older schema still imports', () async {
      final repo = DataBackupRepository(db, prefs);
      final payload = await repo.buildBackup();
      final older = rewriteDb(payload.bytes, (bytes) {
        ByteData.sublistView(
          bytes,
          60,
          64,
        ).setUint32(0, AppDatabase.currentSchemaVersion - 1);
      });
      await repo.importFromBytes(older);
    });

    test('a payload that is not a SQLite file is refused', () async {
      final repo = DataBackupRepository(db, prefs);
      final payload = await repo.buildBackup();
      final broken = rewriteDb(payload.bytes, (bytes) => bytes[0] = 0);

      await expectLater(
        repo.importFromBytes(broken),
        throwsA(isA<FormatException>()),
      );
      await expectLiveDataKept();
    });

    test('a corrupted body behind a valid header is refused', () async {
      final repo = DataBackupRepository(db, prefs);
      final payload = await repo.buildBackup();
      // Keep the 100-byte header, cut the rest short: header checks pass.
      final truncated = (() {
        final map =
            jsonDecode(utf8.decode(gzip.decode(payload.bytes)))
                as Map<String, dynamic>;
        final dbBytes = base64Decode(map['databaseBase64'] as String);
        final cut = Uint8List.fromList(dbBytes.sublist(0, 4096 + 200));
        // Scribble over the first page's body after the header.
        for (var i = 120; i < cut.length; i++) {
          cut[i] = 0x5A;
        }
        map['databaseBase64'] = base64Encode(cut);
        return Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(map))));
      })();

      await expectLater(
        repo.importFromBytes(truncated),
        throwsA(isA<FormatException>()),
      );
      await expectLiveDataKept();
      expect(File('${dbFile.path}.importing').existsSync(), isFalse);
    });
  });

  group('device-local prefs', () {
    test('are left out of a backup and keep this device\'s values', () async {
      await prefs.setString('app_update_pending_download_id', 'old-phone');
      await prefs.setInt('rest_timer_deadline_ms', 123);
      await prefs.setString('theme_id', 'forest');
      final repo = DataBackupRepository(db, prefs);
      final payload = await repo.buildBackup();
      final map =
          jsonDecode(utf8.decode(gzip.decode(payload.bytes)))
              as Map<String, dynamic>;
      final exported = map['prefs'] as Map<String, dynamic>;
      expect(exported.containsKey('app_update_pending_download_id'), isFalse);
      expect(exported.containsKey('rest_timer_deadline_ms'), isFalse);
      expect(exported['theme_id'], 'forest');

      // This device has its own in-flight state; an import keeps it.
      await prefs.setString('app_update_pending_download_id', 'this-phone');
      await prefs.setString('theme_id', 'ink');
      await repo.importFromBytes(payload.bytes);
      expect(prefs.getString('app_update_pending_download_id'), 'this-phone');
      expect(prefs.getString('theme_id'), 'forest');
    });
  });
}
