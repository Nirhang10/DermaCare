class ProgressPhoto {
  const ProgressPhoto({
    required this.id,
    required this.angle,
    required this.fileSize,
    required this.contentType,
    required this.signedUrl,
    required this.createdAt,
  });

  final String id;
  final String angle;
  final int fileSize;
  final String contentType;
  final String signedUrl;
  final DateTime createdAt;

  factory ProgressPhoto.fromJson(Map<String, dynamic> json) {
    final size = json['file_size'];
    return ProgressPhoto(
      id: json['id']?.toString() ?? '',
      angle: json['angle']?.toString() ?? '',
      fileSize: size is num ? size.toInt() : int.parse(size.toString()),
      contentType: json['content_type']?.toString() ?? '',
      signedUrl: json['signed_url']?.toString() ?? '',
      createdAt: DateTime.parse(json['created_at'].toString()),
    );
  }

  String get dateText {
    final now = DateTime.now();
    final diff = now.difference(createdAt).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return '$diff days ago';
    if (diff < 30) return '${(diff / 7).floor()} weeks ago';
    return '${createdAt.day}/${createdAt.month}/${createdAt.year}';
  }

  String get fileSizeText {
    if (fileSize < 1024 * 1024) return '${(fileSize / 1024).ceil()} KB';
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
