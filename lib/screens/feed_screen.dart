import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/media_item.dart';
import '../providers/media_providers.dart';
import '../widgets/photo_feed_item.dart';
import '../widgets/video_feed_item.dart';
import '../widgets/tag_bottom_sheet.dart';

class FeedScreen extends ConsumerStatefulWidget {
  const FeedScreen({super.key});

  @override
  ConsumerState<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends ConsumerState<FeedScreen>
    with SingleTickerProviderStateMixin {
  late PageController _pageController;
  int _currentIndex = 0;
  bool _showHeartAnimation = false;
  late AnimationController _heartAnimController;
  late Animation<double> _heartScaleAnimation;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    _heartAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _heartScaleAnimation = Tween<double>(begin: 0.0, end: 1.2).animate(
      CurvedAnimation(parent: _heartAnimController, curve: Curves.elasticOut),
    );

    _pageController.addListener(_pageScrollListener);
  }

  void _pageScrollListener() {
    if (_pageController.hasClients &&
        _pageController.position.pixels >=
            _pageController.position.maxScrollExtent - 200) {
      ref.read(mediaFeedProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _heartAnimController.dispose();
    _pageController.removeListener(_pageScrollListener);
    _pageController.dispose();
    super.dispose();
  }

  void _triggerHeartAnimation(MediaItem item) {
    HapticFeedback.mediumImpact();
    if (!item.tags.contains('favorite')) {
      ref.read(mediaFeedProvider.notifier).toggleFavorite(item);
    }
    setState(() {
      _showHeartAnimation = true;
    });
    _heartAnimController.forward(from: 0.0).then((_) {
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) {
          setState(() {
            _showHeartAnimation = false;
          });
        }
      });
    });
  }

  void _showTagSheet(MediaItem item) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => TagBottomSheet(item: item),
    );
  }

  void _showDeleteDialog(MediaItem item) {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF222222),
          title: Row(
            children: const [
              Icon(Icons.delete_forever, color: Colors.redAccent),
              SizedBox(width: 8),
              Text('Delete Media', style: TextStyle(color: Colors.white)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Are you sure you want to delete "${item.path.split(Platform.pathSeparator).last}"?',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 12),
              const Text(
                'Choose how you want to remove it:',
                style: TextStyle(color: Colors.white54, fontSize: 13),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.orangeAccent,
                side: const BorderSide(color: Colors.orangeAccent),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                ref.read(mediaFeedProvider.notifier).deleteItem(item, deleteFile: false);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Removed from Feed index')),
                );
              },
              child: const Text('Remove from Feed'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(ctx);
                ref.read(mediaFeedProvider.notifier).deleteItem(item, deleteFile: true);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('File permanently deleted from device')),
                );
              },
              child: const Text('Delete File'),
            ),
          ],
        );
      },
    );
  }

  void _showMediaDetailsDialog(MediaItem item) {
    HapticFeedback.lightImpact();
    final file = File(item.path);
    int sizeBytes = 0;
    try {
      if (file.existsSync()) {
        sizeBytes = file.lengthSync();
      }
    } catch (_) {}

    final sizeMb = (sizeBytes / (1024 * 1024)).toStringAsFixed(2);
    final date = DateTime.fromMillisecondsSinceEpoch(item.timestamp);
    final dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    item.type == MediaType.video
                        ? Icons.videocam
                        : Icons.photo,
                    color: Colors.blueAccent,
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'Media Information',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildDetailRow('File Name', item.path.split(Platform.pathSeparator).last),
              _buildDetailRow('Type', item.type == MediaType.video ? 'Video' : 'Photo'),
              _buildDetailRow('Size', '$sizeMb MB'),
              _buildDetailRow('Date', dateStr),
              _buildDetailRow('Path', item.path),
              _buildDetailRow('Tags', item.tags.isEmpty ? 'None' : item.tags.join(', ')),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showSourceSelectorSheet() async {
    HapticFeedback.lightImpact();
    final currentFolder = ref.read(selectedSourceFolderProvider);

    await showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(Icons.folder_copy, color: Colors.blueAccent),
                  SizedBox(width: 10),
                  Text(
                    'Media Storage Source',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.photo_library, color: Colors.white70),
                title: const Text(
                  'Default Device Gallery',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: const Text(
                  'Scan all internal photos and videos',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
                trailing: currentFolder == null
                    ? const Icon(Icons.check_circle, color: Colors.blueAccent)
                    : null,
                onTap: () {
                  Navigator.pop(ctx);
                  ref.read(mediaFeedProvider.notifier).setSourceFolder(null);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Switched to Device Gallery')),
                  );
                },
              ),
              const Divider(color: Colors.white24),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.usb, color: Colors.white70),
                title: const Text(
                  'Custom Folder / External Device',
                  style: TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  currentFolder ??
                      'Choose specific directory, USB drive, or SD card',
                  style: TextStyle(
                    color: currentFolder != null
                        ? Colors.blueAccent
                        : Colors.white54,
                    fontSize: 12,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: currentFolder != null
                    ? const Icon(Icons.check_circle, color: Colors.blueAccent)
                    : null,
                onTap: () async {
                  Navigator.pop(ctx);
                  final selectedDir =
                      await FilePickerPlatform.instance.getDirectoryPath();
                  if (selectedDir != null) {
                    ref
                        .read(mediaFeedProvider.notifier)
                        .setSourceFolder(selectedDir);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Reading from: $selectedDir'),
                        ),
                      );
                    }
                  }
                },
              ),
              if (currentFolder != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.blueAccent,
                      side: const BorderSide(color: Colors.blueAccent),
                    ),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Rescan Selected Folder'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      ref.read(mediaFeedProvider.notifier).rescan();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Rescanning folder...')),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _onVideoFinished() {
    final autoAdvance = ref.read(autoAdvanceProvider);
    if (autoAdvance && _pageController.hasClients) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  void _openReelAtIndex(int index) {
    HapticFeedback.lightImpact();
    setState(() {
      _currentIndex = index;
    });
    ref.read(isGridViewProvider.notifier).state = false;
    _pageController = PageController(initialPage: index);
    _pageController.addListener(_pageScrollListener);
  }

  @override
  Widget build(BuildContext context) {
    final feedState = ref.watch(mediaFeedProvider);
    final selectedTags = ref.watch(selectedTagsProvider);
    final isShuffle = ref.watch(shuffleModeProvider);
    final currentFolder = ref.watch(selectedSourceFolderProvider);
    final mediaTypeFilter = ref.watch(mediaTypeFilterProvider);
    final isGridView = ref.watch(isGridViewProvider);
    final autoAdvance = ref.watch(autoAdvanceProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: isGridView ? Colors.black87 : Colors.transparent,
        elevation: 0,
        title: _buildFilterBar(selectedTags),
        actions: [
          // Grid View vs Reels Feed Switcher
          IconButton(
            tooltip: isGridView ? 'Switch to Reels Feed' : 'Switch to Grid View',
            icon: Icon(
              isGridView ? Icons.view_carousel_outlined : Icons.grid_view,
              color: isGridView ? Colors.blueAccent : Colors.white,
            ),
            onPressed: () {
              HapticFeedback.lightImpact();
              ref.read(isGridViewProvider.notifier).state = !isGridView;
              if (!isGridView) {
                _pageController = PageController(initialPage: _currentIndex);
                _pageController.addListener(_pageScrollListener);
              }
            },
          ),

          // Auto-Advance Toggle (Reels auto-play next)
          if (!isGridView)
            IconButton(
              tooltip: autoAdvance ? 'Auto-Advance: ON' : 'Auto-Advance: OFF (Loop)',
              icon: Icon(
                autoAdvance ? Icons.play_circle_fill : Icons.repeat,
                color: autoAdvance ? Colors.blueAccent : Colors.white70,
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                final newState = !autoAdvance;
                ref.read(autoAdvanceProvider.notifier).state = newState;
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    duration: const Duration(seconds: 1),
                    content: Text(
                      newState
                          ? 'Auto-Advance: ON (Plays next video automatically)'
                          : 'Auto-Advance: OFF (Loops current video)',
                    ),
                  ),
                );
              },
            ),

          // Media Type Filter (All, Photos Only, Videos Only)
          PopupMenuButton<MediaType?>(
            tooltip: 'Filter Media Type',
            icon: Icon(
              mediaTypeFilter == null
                  ? Icons.perm_media_outlined
                  : (mediaTypeFilter == MediaType.photo
                      ? Icons.image
                      : Icons.videocam),
              color: mediaTypeFilter != null
                  ? Colors.blueAccent
                  : Colors.white,
            ),
            color: const Color(0xFF252525),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onSelected: (type) {
              HapticFeedback.lightImpact();
              ref.read(mediaTypeFilterProvider.notifier).state = type;
              ref.read(mediaFeedProvider.notifier).loadMore(refresh: true);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  duration: const Duration(seconds: 1),
                  content: Text(
                    type == null
                        ? 'Showing All Media (Photos & Videos)'
                        : (type == MediaType.photo
                            ? 'Showing Photos Only'
                            : 'Showing Videos Only'),
                  ),
                ),
              );
            },
            itemBuilder: (context) => [
              PopupMenuItem<MediaType?>(
                value: null,
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_mosaic,
                      color: mediaTypeFilter == null
                          ? Colors.blueAccent
                          : Colors.white70,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'All Media',
                      style: TextStyle(
                        color: mediaTypeFilter == null
                            ? Colors.blueAccent
                            : Colors.white,
                        fontWeight: mediaTypeFilter == null
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem<MediaType?>(
                value: MediaType.photo,
                child: Row(
                  children: [
                    Icon(
                      Icons.image,
                      color: mediaTypeFilter == MediaType.photo
                          ? Colors.blueAccent
                          : Colors.white70,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Photos Only',
                      style: TextStyle(
                        color: mediaTypeFilter == MediaType.photo
                            ? Colors.blueAccent
                            : Colors.white,
                        fontWeight: mediaTypeFilter == MediaType.photo
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuItem<MediaType?>(
                value: MediaType.video,
                child: Row(
                  children: [
                    Icon(
                      Icons.videocam,
                      color: mediaTypeFilter == MediaType.video
                          ? Colors.blueAccent
                          : Colors.white70,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Videos Only',
                      style: TextStyle(
                        color: mediaTypeFilter == MediaType.video
                            ? Colors.blueAccent
                            : Colors.white,
                        fontWeight: mediaTypeFilter == MediaType.video
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Storage Folder Selector
          IconButton(
            tooltip: 'Select Media Source / External Device',
            icon: Stack(
              children: [
                Icon(
                  currentFolder != null
                      ? Icons.folder_special
                      : Icons.folder_open,
                  color:
                      currentFolder != null ? Colors.blueAccent : Colors.white,
                ),
                if (currentFolder != null)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.blueAccent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: _showSourceSelectorSheet,
          ),

          // Shuffle Toggle
          IconButton(
            tooltip: 'Toggle Shuffle',
            icon: Icon(
              Icons.shuffle,
              color: isShuffle ? Colors.blueAccent : Colors.white,
            ),
            onPressed: () {
              HapticFeedback.lightImpact();
              ref.read(shuffleModeProvider.notifier).state = !isShuffle;
              ref.read(mediaFeedProvider.notifier).loadMore(refresh: true);
            },
          ),
        ],
      ),
      body: feedState.when(
        data: (items) {
          if (items.isEmpty) {
            String emptyMsg;
            if (mediaTypeFilter == MediaType.photo) {
              emptyMsg = currentFolder != null
                  ? 'No photos found in selected folder'
                  : 'No photos found in gallery';
            } else if (mediaTypeFilter == MediaType.video) {
              emptyMsg = currentFolder != null
                  ? 'No videos found in selected folder'
                  : 'No videos found in gallery';
            } else {
              emptyMsg = currentFolder != null
                  ? 'No media files found in selected folder'
                  : 'No media found in gallery';
            }

            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    mediaTypeFilter == MediaType.photo
                        ? Icons.photo_outlined
                        : (mediaTypeFilter == MediaType.video
                            ? Icons.videocam_outlined
                            : Icons.perm_media_outlined),
                    size: 64,
                    color: Colors.white38,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    emptyMsg,
                    style: const TextStyle(color: Colors.white70, fontSize: 16),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.folder_open),
                    label: const Text('Change Media Folder'),
                    onPressed: _showSourceSelectorSheet,
                  ),
                ],
              ),
            );
          }

          // GRID VIEW MODE
          if (isGridView) {
            return SafeArea(
              child: GridView.builder(
                padding: const EdgeInsets.all(4),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 4,
                  mainAxisSpacing: 4,
                  childAspectRatio: 0.8,
                ),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  final isFav = item.tags.contains('favorite');
                  final imagePath = item.thumbnailPath ?? item.path;

                  return GestureDetector(
                    onTap: () => _openReelAtIndex(index),
                    onLongPress: () => _showTagSheet(item),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: File(imagePath).existsSync()
                              ? Image.file(
                                  File(imagePath),
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  color: Colors.grey[900],
                                  child: const Icon(Icons.broken_image,
                                      color: Colors.white38),
                                ),
                        ),
                        // Video duration / icon overlay
                        if (item.type == MediaType.video)
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Icon(
                                Icons.videocam,
                                color: Colors.white,
                                size: 14,
                              ),
                            ),
                          ),
                        // Favorite Heart Badge
                        if (isFav)
                          const Positioned(
                            top: 6,
                            left: 6,
                            child: Icon(
                              Icons.favorite,
                              color: Colors.redAccent,
                              size: 16,
                            ),
                          ),
                        // Tags count pill
                        if (item.tags.isNotEmpty)
                          Positioned(
                            bottom: 6,
                            left: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: Colors.black87,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                    color: Colors.blueAccent.withValues(alpha: 0.5)),
                              ),
                              child: Text(
                                '#${item.tags.first}${item.tags.length > 1 ? ' +${item.tags.length - 1}' : ''}',
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 9),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            );
          }

          // FULL SCREEN REELS FEED MODE
          return Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                scrollDirection: Axis.vertical,
                itemCount: items.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
                itemBuilder: (context, index) {
                  final item = items[index];
                  final isActive = index == _currentIndex;
                  final isFav = item.tags.contains('favorite');

                  Widget feedItem;
                  if (item.type == MediaType.photo) {
                    feedItem = PhotoFeedItem(
                      item: item,
                      onDoubleTap: () => _triggerHeartAnimation(item),
                    );
                  } else {
                    feedItem = VideoFeedItem(
                      item: item,
                      isActive: isActive,
                      autoAdvance: autoAdvance,
                      onDoubleTap: () => _triggerHeartAnimation(item),
                      onFinished: _onVideoFinished,
                    );
                  }

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      GestureDetector(
                        onLongPress: () => _showTagSheet(item),
                        child: feedItem,
                      ),

                      // Bottom Info Bar (File name & tags)
                      Positioned(
                        left: 16,
                        bottom: item.type == MediaType.video ? 36 : 24,
                        right: 80,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.path.split(Platform.pathSeparator).last,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                shadows: [
                                  Shadow(
                                    color: Colors.black87,
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (item.tags.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 4,
                                runSpacing: 4,
                                children: item.tags.map((tag) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: tag == 'favorite'
                                            ? Colors.redAccent
                                            : Colors.blueAccent.withValues(alpha: 0.6),
                                        width: 1,
                                      ),
                                    ),
                                    child: Text(
                                      '#$tag',
                                      style: TextStyle(
                                        color: tag == 'favorite'
                                            ? Colors.redAccent
                                            : Colors.white,
                                        fontSize: 11,
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),

                      // Reels Vertical Action Bar (Right side)
                      Positioned(
                        right: 12,
                        bottom: item.type == MediaType.video ? 50 : 36,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Favorite Button
                            _buildActionButton(
                              icon: isFav ? Icons.favorite : Icons.favorite_border,
                              color: isFav ? Colors.redAccent : Colors.white,
                              label: 'Like',
                              onTap: () {
                                HapticFeedback.lightImpact();
                                ref
                                    .read(mediaFeedProvider.notifier)
                                    .toggleFavorite(item);
                              },
                            ),
                            const SizedBox(height: 16),

                            // Tags Button
                            _buildActionButton(
                              icon: Icons.local_offer_outlined,
                              color: Colors.white,
                              label: item.tags.isEmpty
                                  ? 'Tag'
                                  : '${item.tags.length}',
                              onTap: () => _showTagSheet(item),
                            ),
                            const SizedBox(height: 16),

                            // Details / Info Button
                            _buildActionButton(
                              icon: Icons.info_outline,
                              color: Colors.white,
                              label: 'Info',
                              onTap: () => _showMediaDetailsDialog(item),
                            ),
                            const SizedBox(height: 16),

                            // Delete Button
                            _buildActionButton(
                              icon: Icons.delete_outline,
                              color: Colors.white70,
                              label: 'Delete',
                              onTap: () => _showDeleteDialog(item),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),

              // Double-tap Big Heart Pop Animation
              if (_showHeartAnimation)
                Center(
                  child: ScaleTransition(
                    scale: _heartScaleAnimation,
                    child: const Icon(
                      Icons.favorite,
                      color: Colors.redAccent,
                      size: 110,
                      shadows: [
                        Shadow(
                          color: Colors.black54,
                          blurRadius: 16,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: Colors.blueAccent),
        ),
        error: (err, stack) => Center(
          child: Text(
            'Error: $err',
            style: const TextStyle(color: Colors.red),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black45,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white12),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              shadows: [
                Shadow(color: Colors.black87, blurRadius: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(Set<String> selectedTags) {
    final tags = ['favorite', 'important', 'work', 'study'];
    final isAllSelected = selectedTags.isEmpty;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          // "All" chip
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: ChoiceChip(
              label: const Text('All'),
              selected: isAllSelected,
              onSelected: (selected) {
                HapticFeedback.lightImpact();
                if (selected) {
                  ref.read(selectedTagsProvider.notifier).state = {};
                  ref.read(mediaFeedProvider.notifier).loadMore(refresh: true);
                }
              },
            ),
          ),

          // Specific tag chips (Multi-select)
          ...tags.map((tag) {
            final isSelected = selectedTags.contains(tag);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: FilterChip(
                label: Text(tag),
                selected: isSelected,
                selectedColor: Colors.blueAccent.withValues(alpha: 0.3),
                checkmarkColor: Colors.blueAccent,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.blueAccent : Colors.white70,
                  fontSize: 12,
                ),
                backgroundColor: Colors.white12,
                onSelected: (selected) {
                  HapticFeedback.lightImpact();
                  final current = Set<String>.from(selectedTags);
                  if (selected) {
                    current.add(tag);
                  } else {
                    current.remove(tag);
                  }
                  ref.read(selectedTagsProvider.notifier).state = current;
                  ref.read(mediaFeedProvider.notifier).loadMore(refresh: true);
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}
