import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../models/photo_category.dart';
import '../../models/photo_item.dart';
import '../../models/photo_learning_profile.dart';
import '../../models/photo_quality.dart';
import '../../models/photo_format_group.dart';
import 'i_storage_service.dart';

class SqfliteStorageService implements IStorageService {
  SqfliteStorageService({
    DatabaseFactory? databaseFactory,
    String? databasePath,
  }) : _databaseFactory = databaseFactory,
       _databasePath = databasePath;

  static const String _databaseName = 'smart_album_offline.db';
  static const String _photoTableName = 'photos';

  final DatabaseFactory? _databaseFactory;
  final String? _databasePath;

  Database? _database;

  @override
  Future<void> initialize() async {
    if (_database != null) {
      return;
    }

    final databaseFactory = await _resolveDatabaseFactory();
    final databasePath =
        _databasePath ??
        p.join(await databaseFactory.getDatabasesPath(), _databaseName);

    _database = await databaseFactory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, version) async {
          await _createSchema(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute(
              'ALTER TABLE $_photoTableName ADD COLUMN file_name TEXT NOT NULL DEFAULT \'\'',
            );
            await db.execute(
              'ALTER TABLE $_photoTableName ADD COLUMN format_group TEXT NOT NULL DEFAULT \'other\'',
            );
            await db.execute(
              'ALTER TABLE $_photoTableName ADD COLUMN learning_profile_json TEXT',
            );
          }
        },
      ),
    );
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE $_photoTableName (
        id TEXT PRIMARY KEY,
        asset_entity_id TEXT,
        file_name TEXT NOT NULL,
        absolute_path TEXT NOT NULL,
        thumbnail_path TEXT,
        captured_at TEXT NOT NULL,
        captured_at_millis INTEGER NOT NULL,
        width INTEGER NOT NULL,
        height INTEGER NOT NULL,
        file_size_in_bytes INTEGER NOT NULL,
        format_group TEXT NOT NULL,
        category_json TEXT,
        learning_profile_json TEXT,
        quality_json TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_photos_captured_at_millis
      ON $_photoTableName (captured_at_millis DESC)
    ''');
  }

  @override
  Future<void> batchInsertPhotos(List<PhotoItem> photos) async {
    final db = await _ensureDatabase();
    final batch = db.batch();

    for (final photo in photos) {
      batch.insert(
        _photoTableName,
        _toDatabaseRow(photo),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  @override
  Future<List<PhotoItem>> queryPhotosByCapturedTime({
    required int limit,
    DateTime? cursorCapturedAtExclusive,
    bool descending = true,
  }) async {
    final db = await _ensureDatabase();
    final rows = await db.query(
      _photoTableName,
      where: cursorCapturedAtExclusive == null
          ? null
          : 'captured_at_millis ${descending ? '<' : '>'} ?',
      whereArgs: cursorCapturedAtExclusive == null
          ? null
          : <Object>[cursorCapturedAtExclusive.millisecondsSinceEpoch],
      orderBy: 'captured_at_millis ${descending ? 'DESC' : 'ASC'}',
      limit: limit,
    );

    return rows.map(_fromDatabaseRow).toList(growable: false);
  }

  @override
  Future<PhotoItem?> getPhotoById(String photoId) async {
    final db = await _ensureDatabase();
    final rows = await db.query(
      _photoTableName,
      where: 'id = ?',
      whereArgs: <Object>[photoId],
      limit: 1,
    );

    if (rows.isEmpty) {
      return null;
    }

    return _fromDatabaseRow(rows.first);
  }

  @override
  Future<void> updatePhotoCategory({
    required String photoId,
    required PhotoCategory category,
  }) async {
    final db = await _ensureDatabase();
    await db.update(
      _photoTableName,
      <String, Object?>{
        'category_json': jsonEncode(category.toJson()),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: <Object>[photoId],
    );
  }

  @override
  Future<void> updatePhotoQuality({
    required String photoId,
    required PhotoQuality quality,
  }) async {
    final db = await _ensureDatabase();
    await db.update(
      _photoTableName,
      <String, Object?>{
        'quality_json': jsonEncode(quality.toJson()),
        'updated_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: <Object>[photoId],
    );
  }

  @override
  Future<void> deletePhotoById(String photoId) async {
    final db = await _ensureDatabase();
    await db.delete(
      _photoTableName,
      where: 'id = ?',
      whereArgs: <Object>[photoId],
    );
  }

  @override
  Future<int> countPhotos() async {
    final db = await _ensureDatabase();
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS count FROM $_photoTableName',
    );
    return sqflite.Sqflite.firstIntValue(result) ?? 0;
  }

  Future<List<String>> getAllPhotoIds() async {
    final db = await _ensureDatabase();
    final rows = await db.query(_photoTableName, columns: const <String>['id']);

    return rows
        .map((row) => row['id']?.toString())
        .whereType<String>()
        .toList(growable: false);
  }

  @override
  Future<void> clearAllPhotos() async {
    final db = await _ensureDatabase();
    await db.delete(_photoTableName);
  }

  Future<Database> _ensureDatabase() async {
    await initialize();
    return _database!;
  }

  Future<DatabaseFactory> _resolveDatabaseFactory() async {
    if (_databaseFactory != null) {
      return _databaseFactory;
    }

    if (kIsWeb) {
      throw UnsupportedError('当前版本暂不支持 Web 本地数据库。');
    }

    return switch (defaultTargetPlatform) {
      TargetPlatform.windows || TargetPlatform.linux => _resolveFfiFactory(),
      TargetPlatform.android => sqflite.databaseFactory,
      TargetPlatform.iOS => sqflite.databaseFactory,
      TargetPlatform.macOS => sqflite.databaseFactory,
      TargetPlatform.fuchsia => sqflite.databaseFactory,
    };
  }

  DatabaseFactory _resolveFfiFactory() {
    sqfliteFfiInit();
    return databaseFactoryFfi;
  }

  Map<String, Object?> _toDatabaseRow(PhotoItem photo) {
    return <String, Object?>{
      'id': photo.id,
      'asset_entity_id': photo.assetEntityId,
      'file_name': photo.fileName,
      'absolute_path': photo.absolutePath,
      'thumbnail_path': photo.thumbnailPath,
      'captured_at': photo.capturedAt.toIso8601String(),
      'captured_at_millis': photo.capturedAt.millisecondsSinceEpoch,
      'width': photo.width,
      'height': photo.height,
      'file_size_in_bytes': photo.fileSizeInBytes,
      'format_group': photo.formatGroup.name,
      'category_json': photo.category == null
          ? null
          : jsonEncode(photo.category!.toJson()),
      'learning_profile_json': photo.learningProfile == null
          ? null
          : jsonEncode(photo.learningProfile!.toJson()),
      'quality_json': photo.quality == null
          ? null
          : jsonEncode(photo.quality!.toJson()),
      'created_at': photo.createdAt.toIso8601String(),
      'updated_at': photo.updatedAt.toIso8601String(),
    };
  }

  PhotoItem _fromDatabaseRow(Map<String, Object?> row) {
    final categoryJson = row['category_json']?.toString();
    final learningProfileJson = row['learning_profile_json']?.toString();
    final qualityJson = row['quality_json']?.toString();

    return PhotoItem(
      id: row['id']?.toString() ?? '',
      assetEntityId: row['asset_entity_id']?.toString(),
      fileName: row['file_name']?.toString() ?? row['id']?.toString() ?? '',
      absolutePath: row['absolute_path']?.toString() ?? '',
      thumbnailPath: row['thumbnail_path']?.toString(),
      capturedAt:
          DateTime.tryParse(row['captured_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(
            _readInt(row['captured_at_millis']),
          ),
      width: _readInt(row['width']),
      height: _readInt(row['height']),
      fileSizeInBytes: _readInt(row['file_size_in_bytes']),
      formatGroup: parsePhotoFormatGroup(row['format_group']?.toString()),
      category: categoryJson == null || categoryJson.isEmpty
          ? null
          : PhotoCategory.fromJson(
              jsonDecode(categoryJson) as Map<String, dynamic>,
            ),
      learningProfile:
          learningProfileJson == null || learningProfileJson.isEmpty
          ? null
          : PhotoLearningProfile.fromJson(
              jsonDecode(learningProfileJson) as Map<String, dynamic>,
            ),
      quality: qualityJson == null || qualityJson.isEmpty
          ? null
          : PhotoQuality.fromJson(
              jsonDecode(qualityJson) as Map<String, dynamic>,
            ),
      createdAt:
          DateTime.tryParse(row['created_at']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(row['updated_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

int _readInt(Object? rawValue) {
  if (rawValue is int) {
    return rawValue;
  }

  if (rawValue is num) {
    return rawValue.round();
  }

  if (rawValue is String) {
    return int.tryParse(rawValue) ?? double.tryParse(rawValue)?.round() ?? 0;
  }

  return 0;
}
