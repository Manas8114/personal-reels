import 'dart:io';
import '../models/media_item.dart';
import '../services/database_helper.dart';

class MediaRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<List<MediaItem>> getMediaItems({
    int limit = 10,
    int offset = 0,
    List<String>? tags,
    bool shuffle = false,
    MediaType? typeFilter,
  }) async {
    final db = await _dbHelper.database;
    
    List<String> whereClauses = [];
    List<Object> whereArgs = [];

    if (tags != null && tags.isNotEmpty) {
      for (final tag in tags) {
        if (tag.isNotEmpty && tag != 'All') {
          whereClauses.add('tags LIKE ?');
          whereArgs.add('%$tag%');
        }
      }
    }

    if (typeFilter != null) {
      whereClauses.add('type = ?');
      whereArgs.add(typeFilter == MediaType.photo ? 0 : 1);
    }

    String? where = whereClauses.isNotEmpty ? whereClauses.join(' AND ') : null;
    String orderBy = shuffle ? 'RANDOM()' : 'timestamp DESC';

    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableMedia,
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );

    return maps.map((map) => MediaItem.fromMap(map)).toList();
  }
  
  Future<void> updateTags(String id, List<String> tags) async {
    final db = await _dbHelper.database;
    await db.update(
      DatabaseHelper.tableMedia,
      {'tags': tags.join(',')},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteMediaItem(
    String id, {
    bool deletePhysicalFile = false,
    String? filePath,
    String? thumbnailPath,
  }) async {
    final db = await _dbHelper.database;
    await db.delete(
      DatabaseHelper.tableMedia,
      where: 'id = ?',
      whereArgs: [id],
    );

    if (thumbnailPath != null && thumbnailPath.isNotEmpty) {
      try {
        final thumbFile = File(thumbnailPath);
        if (thumbFile.existsSync()) {
          thumbFile.deleteSync();
        }
      } catch (_) {}
    }

    if (deletePhysicalFile && filePath != null && filePath.isNotEmpty) {
      try {
        final mediaFile = File(filePath);
        if (mediaFile.existsSync()) {
          mediaFile.deleteSync();
        }
      } catch (_) {}
    }
  }
}
