enum MediaType { photo, video }

class MediaItem {
  final String id;
  final String path;
  final MediaType type;
  final int timestamp; // Unix timestamp in milliseconds
  final int? duration; // Duration in milliseconds for video
  final String? thumbnailPath;
  final List<String> tags;

  MediaItem({
    required this.id,
    required this.path,
    required this.type,
    required this.timestamp,
    this.duration,
    this.thumbnailPath,
    this.tags = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'path': path,
      'type': type == MediaType.photo ? 0 : 1,
      'timestamp': timestamp,
      'duration': duration,
      'thumbnail_path': thumbnailPath,
      'tags': tags.join(','),
    };
  }

  factory MediaItem.fromMap(Map<String, dynamic> map) {
    return MediaItem(
      id: map['id'] as String,
      path: map['path'] as String,
      type: map['type'] == 0 ? MediaType.photo : MediaType.video,
      timestamp: map['timestamp'] as int,
      duration: map['duration'] as int?,
      thumbnailPath: map['thumbnail_path'] as String?,
      tags: (map['tags'] as String).isEmpty ? [] : (map['tags'] as String).split(','),
    );
  }

  MediaItem copyWith({
    String? id,
    String? path,
    MediaType? type,
    int? timestamp,
    int? duration,
    String? thumbnailPath,
    List<String>? tags,
  }) {
    return MediaItem(
      id: id ?? this.id,
      path: path ?? this.path,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      duration: duration ?? this.duration,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      tags: tags ?? this.tags,
    );
  }
}
