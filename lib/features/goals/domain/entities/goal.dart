class Goal {
  final String id;
  final String title;
  final String? description;
  final double targetValue;
  final double currentValue;
  final String? unit;
  final DateTime? startDate;
  final DateTime? deadline;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String userId;

  const Goal({
    required this.id,
    required this.title,
    this.description,
    this.targetValue = 100.0,
    this.currentValue = 0.0,
    this.unit = '%',
    this.startDate,
    this.deadline,
    this.status = 'active',
    required this.createdAt,
    required this.updatedAt,
    required this.userId,
  });

  double get progressPercentage {
    if (targetValue <= 0) return 0.0;
    final progress = currentValue / targetValue;
    return progress.clamp(0.0, 1.0);
  }

  bool get isCompleted => status == 'completed' || currentValue >= targetValue;

  Goal copyWith({
    String? id,
    String? title,
    String? description,
    double? targetValue,
    double? currentValue,
    String? unit,
    DateTime? startDate,
    DateTime? deadline,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? userId,
  }) {
    return Goal(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      targetValue: targetValue ?? this.targetValue,
      currentValue: currentValue ?? this.currentValue,
      unit: unit ?? this.unit,
      startDate: startDate ?? this.startDate,
      deadline: deadline ?? this.deadline,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      userId: userId ?? this.userId,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'targetValue': targetValue,
      'currentValue': currentValue,
      'unit': unit,
      'startDate': startDate?.millisecondsSinceEpoch,
      'deadline': deadline?.millisecondsSinceEpoch,
      'status': status,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
      'userId': userId,
    };
  }

  factory Goal.fromMap(Map<String, dynamic> map) {
    return Goal(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String?,
      targetValue: (map['targetValue'] as num?)?.toDouble() ?? 100.0,
      currentValue: (map['currentValue'] as num?)?.toDouble() ?? 0.0,
      unit: map['unit'] as String? ?? '%',
      startDate: map['startDate'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['startDate'] as int)
          : null,
      deadline: map['deadline'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['deadline'] as int)
          : null,
      status: map['status'] as String? ?? 'active',
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updatedAt'] as int),
      userId: map['userId'] as String? ?? 'anonymous',
    );
  }
}
