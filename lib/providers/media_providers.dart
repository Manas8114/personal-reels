import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/media_item.dart';
import '../repositories/media_repository.dart';
import '../services/database_helper.dart';
import '../services/media_scanner_service.dart';

final mediaRepositoryProvider = Provider((ref) => MediaRepository());
final mediaScannerServiceProvider = Provider((ref) => MediaScannerService());

final currentTagProvider = StateProvider<String?>((ref) => null);
final selectedTagsProvider = StateProvider<Set<String>>((ref) => {});
final shuffleModeProvider = StateProvider<bool>((ref) => false);
final selectedSourceFolderProvider = StateProvider<String?>((ref) => null);
final mediaTypeFilterProvider = StateProvider<MediaType?>((ref) => null);
final isGridViewProvider = StateProvider<bool>((ref) => false);
final autoAdvanceProvider = StateProvider<bool>((ref) => false);

final mediaFeedProvider = StateNotifierProvider<MediaFeedNotifier, AsyncValue<List<MediaItem>>>((ref) {
  return MediaFeedNotifier(ref);
});

class MediaFeedNotifier extends StateNotifier<AsyncValue<List<MediaItem>>> {
  final Ref _ref;
  int _offset = 0;
  final int _limit = 12;
  bool _hasMore = true;
  static const _prefKeyFolder = 'selected_media_folder';

  MediaFeedNotifier(this._ref) : super(const AsyncValue.loading()) {
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedFolder = prefs.getString(_prefKeyFolder);
    _ref.read(selectedSourceFolderProvider.notifier).state = savedFolder;

    final scanner = _ref.read(mediaScannerServiceProvider);
    await scanner.scanMedia(customFolderPath: savedFolder);

    await loadMore(refresh: true);
  }

  Future<void> setSourceFolder(String? folderPath) async {
    state = const AsyncValue.loading();
    final prefs = await SharedPreferences.getInstance();
    if (folderPath != null && folderPath.isNotEmpty) {
      await prefs.setString(_prefKeyFolder, folderPath);
    } else {
      await prefs.remove(_prefKeyFolder);
    }

    _ref.read(selectedSourceFolderProvider.notifier).state = folderPath;

    // Clear previous index when switching source
    await DatabaseHelper.instance.clearAll();

    final scanner = _ref.read(mediaScannerServiceProvider);
    await scanner.scanMedia(customFolderPath: folderPath);

    await loadMore(refresh: true);
  }

  Future<void> rescan() async {
    state = const AsyncValue.loading();
    final folder = _ref.read(selectedSourceFolderProvider);
    final scanner = _ref.read(mediaScannerServiceProvider);
    await scanner.scanMedia(customFolderPath: folder);
    await loadMore(refresh: true);
  }

  Future<void> loadMore({bool refresh = false}) async {
    if (refresh) {
      _offset = 0;
      _hasMore = true;
    }

    if (!_hasMore) return;

    try {
      final repo = _ref.read(mediaRepositoryProvider);
      final selectedTags = _ref.read(selectedTagsProvider);
      final shuffle = _ref.read(shuffleModeProvider);
      final typeFilter = _ref.read(mediaTypeFilterProvider);

      final newItems = await repo.getMediaItems(
        limit: _limit,
        offset: _offset,
        tags: selectedTags.isNotEmpty ? selectedTags.toList() : null,
        shuffle: shuffle,
        typeFilter: typeFilter,
      );

      if (newItems.length < _limit) {
        _hasMore = false;
      }

      if (refresh) {
        state = AsyncValue.data(newItems);
      } else {
        state = AsyncValue.data([...state.value ?? [], ...newItems]);
      }
      _offset += newItems.length;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateItemTags(MediaItem item, List<String> newTags) async {
    final repo = _ref.read(mediaRepositoryProvider);
    await repo.updateTags(item.id, newTags);

    final currentList = state.value ?? [];
    final index = currentList.indexWhere((e) => e.id == item.id);
    if (index != -1) {
      final updatedList = List<MediaItem>.from(currentList);
      updatedList[index] = item.copyWith(tags: newTags);
      state = AsyncValue.data(updatedList);
    }
  }

  Future<void> toggleFavorite(MediaItem item) async {
    final currentTags = List<String>.from(item.tags);
    if (currentTags.contains('favorite')) {
      currentTags.remove('favorite');
    } else {
      currentTags.add('favorite');
    }
    await updateItemTags(item, currentTags);
  }

  Future<void> deleteItem(MediaItem item, {bool deleteFile = false}) async {
    final repo = _ref.read(mediaRepositoryProvider);
    await repo.deleteMediaItem(
      item.id,
      deletePhysicalFile: deleteFile,
      filePath: item.path,
      thumbnailPath: item.thumbnailPath,
    );

    final currentList = state.value ?? [];
    final updatedList = currentList.where((e) => e.id != item.id).toList();
    state = AsyncValue.data(updatedList);
  }
}
