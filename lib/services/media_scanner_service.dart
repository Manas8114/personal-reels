import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:path_provider/path_provider.dart';
import '../models/media_item.dart';
import 'database_helper.dart';

class MediaScannerService {
  Future<bool> requestPermissions() async {
    final PermissionState ps = await PhotoManager.requestPermissionExtend();
    return ps.isAuth;
  }

  Future<void> scanMedia({String? customFolderPath}) async {
    final appDocDir = await getApplicationDocumentsDirectory();
    final thumbDirPath = '${appDocDir.path}/thumbnails';

    if (customFolderPath != null && customFolderPath.isNotEmpty) {
      await _scanCustomFolder(customFolderPath, thumbDirPath);
      return;
    }

    final isAuth = await requestPermissions();
    if (!isAuth) {
      debugPrint("Permissions not granted");
      return;
    }

    final RootIsolateToken? rootToken = RootIsolateToken.instance;
    if (rootToken == null) return;

    await compute(_scanMediaTask, {
      'rootToken': rootToken,
      'thumbDirPath': thumbDirPath,
    });
  }

  Future<void> _scanCustomFolder(String folderPath, String thumbDirPath) async {
    final dir = Directory(folderPath);
    if (!await dir.exists()) {
      debugPrint("Selected folder does not exist: $folderPath");
      return;
    }

    final DatabaseHelper dbHelper = DatabaseHelper.instance;
    final db = await dbHelper.database;

    final List<Map<String, dynamic>> existingItems =
        await db.query(DatabaseHelper.tableMedia, columns: ['id']);
    final Set<String> existingIds =
        existingItems.map((e) => e['id'] as String).toSet();
    final Set<String> currentFoundIds = {};

    final thumbDir = Directory(thumbDirPath);
    if (!await thumbDir.exists()) {
      await thumbDir.create(recursive: true);
    }

    const imageExts = {'.jpg', '.jpeg', '.png', '.webp', '.heic', '.bmp', '.gif'};
    const videoExts = {'.mp4', '.mov', '.mkv', '.avi', '.webm', '.3gp', '.m4v'};

    try {
      final List<FileSystemEntity> entities =
          dir.listSync(recursive: true, followLinks: false);

      for (var entity in entities) {
        if (entity is! File) continue;

        final path = entity.path;
        final dotIndex = path.lastIndexOf('.');
        if (dotIndex == -1) continue;

        final ext = path.substring(dotIndex).toLowerCase();
        final isImage = imageExts.contains(ext);
        final isVideo = videoExts.contains(ext);

        if (!isImage && !isVideo) continue;

        // Generate consistent ID based on relative/absolute path
        final fileId = path.hashCode.abs().toString();
        currentFoundIds.add(fileId);

        if (!existingIds.contains(fileId)) {
          final stat = entity.statSync();
          final mediaItem = MediaItem(
            id: fileId,
            path: path,
            type: isVideo ? MediaType.video : MediaType.photo,
            timestamp: stat.modified.millisecondsSinceEpoch,
            duration: null,
            thumbnailPath: isImage ? path : null,
            tags: [],
          );

          await db.insert(DatabaseHelper.tableMedia, mediaItem.toMap());
        }
      }
    } catch (e) {
      debugPrint("Error scanning folder: $e");
    }

    // Remove deleted items from db
    final idsToDelete = existingIds.difference(currentFoundIds);
    for (var id in idsToDelete) {
      await db.delete(DatabaseHelper.tableMedia,
          where: 'id = ?', whereArgs: [id]);
    }
  }

  static Future<void> _scanMediaTask(Map<String, dynamic> args) async {
    final RootIsolateToken rootToken = args['rootToken'] as RootIsolateToken;
    final String thumbDirPath = args['thumbDirPath'] as String;

    BackgroundIsolateBinaryMessenger.ensureInitialized(rootToken);

    final DatabaseHelper dbHelper = DatabaseHelper.instance;

    final List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
      type: RequestType.image | RequestType.video,
      onlyAll: true,
    );

    if (albums.isEmpty) return;

    final AssetPathEntity allMedia = albums.first;
    final int assetCount = await allMedia.assetCountAsync;

    final int batchSize = 100;
    final db = await dbHelper.database;
    
    // Get existing items
    final List<Map<String, dynamic>> existingItems = await db.query(DatabaseHelper.tableMedia, columns: ['id']);
    final Set<String> existingIds = existingItems.map((e) => e['id'] as String).toSet();
    final Set<String> currentAssetIds = {};

    final thumbDir = Directory(thumbDirPath);
    if (!await thumbDir.exists()) {
      await thumbDir.create(recursive: true);
    }

    for (int i = 0; i < assetCount; i += batchSize) {
      final List<AssetEntity> assets = await allMedia.getAssetListPaged(page: i ~/ batchSize, size: batchSize);

      for (var asset in assets) {
        currentAssetIds.add(asset.id);

        if (!existingIds.contains(asset.id)) {
          final file = await asset.file;
          if (file == null) continue;

          String? thumbPath;
          // Generate thumbnail
          final thumbData = await asset.thumbnailDataWithSize(const ThumbnailSize(200, 200));
          if (thumbData != null) {
            final thumbFile = File('$thumbDirPath/${asset.id}.jpg');
            await thumbFile.writeAsBytes(thumbData);
            thumbPath = thumbFile.path;
          }

          final mediaItem = MediaItem(
            id: asset.id,
            path: file.path,
            type: asset.type == AssetType.video ? MediaType.video : MediaType.photo,
            timestamp: asset.createDateTime.millisecondsSinceEpoch,
            duration: asset.duration > 0 ? asset.duration * 1000 : null,
            thumbnailPath: thumbPath,
            tags: [],
          );

          await db.insert(DatabaseHelper.tableMedia, mediaItem.toMap());
        }
      }
    }

    // Remove deleted items
    final idsToDelete = existingIds.difference(currentAssetIds);
    for (var id in idsToDelete) {
      await db.delete(DatabaseHelper.tableMedia, where: 'id = ?', whereArgs: [id]);
      final thumbFile = File('$thumbDirPath/$id.jpg');
      if (await thumbFile.exists()) {
        await thumbFile.delete();
      }
    }
  }
}
