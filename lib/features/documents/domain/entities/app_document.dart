class AppDocument {
  final String id;
  final String name;
  final String path;
  final String? fileType;
  final int? fileSize;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String userId;

  const AppDocument({
    required this.id,
    required this.name,
    required this.path,
    this.fileType,
    this.fileSize,
    required this.createdAt,
    required this.updatedAt,
    required this.userId,
  });

  String get formattedSize {
    if (fileSize == null || fileSize! <= 0) return 'Unknown size';
    if (fileSize! < 1024) return '$fileSize B';
    if (fileSize! < 1024 * 1024) return '${(fileSize! / 1024).toStringAsFixed(1)} KB';
    return '${(fileSize! / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  AppDocument copyWith({
    String? id,
    String? name,
    String? path,
    String? fileType,
    int? fileSize,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? userId,
  }) {
    return AppDocument(
      id: id ?? this.id,
      name: name ?? this.name,
      path: path ?? this.path,
      fileType: fileType ?? this.fileType,
      fileSize: fileSize ?? this.fileSize,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      userId: userId ?? this.userId,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'path': path,
      'fileType': fileType,
      'fileSize': fileSize,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
      'userId': userId,
    };
  }

  factory AppDocument.fromMap(Map<String, dynamic> map) {
    return AppDocument(
      id: map['id'] as String,
      name: map['name'] as String,
      path: map['path'] as String,
      fileType: map['fileType'] as String?,
      fileSize: map['fileSize'] as int?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updatedAt'] as int),
      userId: map['userId'] as String? ?? 'anonymous',
    );
  }
}
