import 'dart:io';
import 'package:flutter/material.dart';
import '../models/media_item.dart';

class PhotoFeedItem extends StatelessWidget {
  final MediaItem item;
  final VoidCallback? onDoubleTap;

  const PhotoFeedItem({
    super.key,
    required this.item,
    this.onDoubleTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTap: onDoubleTap,
      child: InteractiveViewer(
        minScale: 1.0,
        maxScale: 4.0,
        child: Image.file(
          File(item.path),
          fit: BoxFit.contain,
          width: double.infinity,
          height: double.infinity,
        ),
      ),
    );
  }
}
