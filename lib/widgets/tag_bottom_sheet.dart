import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/media_item.dart';
import '../providers/media_providers.dart';

class TagBottomSheet extends ConsumerStatefulWidget {
  final MediaItem item;

  const TagBottomSheet({super.key, required this.item});

  @override
  ConsumerState<TagBottomSheet> createState() => _TagBottomSheetState();
}

class _TagBottomSheetState extends ConsumerState<TagBottomSheet> {
  final List<String> _defaultTags = ['favorite', 'important', 'work', 'study'];
  late List<String> _currentTags;
  final TextEditingController _customTagController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _currentTags = List.from(widget.item.tags);
  }

  @override
  void dispose() {
    _customTagController.dispose();
    super.dispose();
  }

  void _toggleTag(String tag) {
    setState(() {
      if (_currentTags.contains(tag)) {
        _currentTags.remove(tag);
      } else {
        _currentTags.add(tag);
      }
    });
    ref.read(mediaFeedProvider.notifier).updateItemTags(widget.item, _currentTags);
  }

  void _addCustomTag() {
    final newTag = _customTagController.text.trim().toLowerCase();
    if (newTag.isNotEmpty && !_currentTags.contains(newTag)) {
      _toggleTag(newTag);
      _customTagController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final allTags = <String>{..._defaultTags, ..._currentTags}.toList();

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 24,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E1E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tags',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8.0,
            runSpacing: 4.0,
            children: allTags.map((tag) {
              final isSelected = _currentTags.contains(tag);
              return FilterChip(
                label: Text(tag),
                selected: isSelected,
                onSelected: (_) => _toggleTag(tag),
                selectedColor: Colors.blueAccent.withValues(alpha: 0.3),
                checkmarkColor: Colors.blueAccent,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.blueAccent : Colors.white70,
                ),
                backgroundColor: Colors.white12,
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _customTagController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Add custom tag...',
                    hintStyle: const TextStyle(color: Colors.white54),
                    filled: true,
                    fillColor: Colors.white12,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                  ),
                  onSubmitted: (_) => _addCustomTag(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.add_circle, color: Colors.blueAccent, size: 36),
                onPressed: _addCustomTag,
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
