enum FocusSessionStatus {
  running,
  paused,
  completed,
  cancelled;

  static FocusSessionStatus fromString(String val) {
    switch (val.toLowerCase()) {
      case 'running':
        return FocusSessionStatus.running;
      case 'paused':
        return FocusSessionStatus.paused;
      case 'completed':
        return FocusSessionStatus.completed;
      case 'cancelled':
        return FocusSessionStatus.cancelled;
      default:
        return FocusSessionStatus.completed;
    }
  }

  String get value => name;
}

class FocusSession {
  final String id;
  final String userId;
  final String? taskId;
  final String? projectId;
  final DateTime startTime;
  final DateTime? endTime;
  final int plannedDuration; // Duration in seconds
  final int actualDuration; // Actual active focused duration in seconds
  final FocusSessionStatus status;
  final int interruptionCount;
  final DateTime createdAt;
  final String? completionReason; // 'completed', 'user_cancelled', 'manual', etc.

  const FocusSession({
    required this.id,
    required this.userId,
    this.taskId,
    this.projectId,
    required this.startTime,
    this.endTime,
    required this.plannedDuration,
    required this.actualDuration,
    required this.status,
    this.interruptionCount = 0,
    required this.createdAt,
    this.completionReason,
  });

  bool get isCompleted => status == FocusSessionStatus.completed;
  bool get isRunning => status == FocusSessionStatus.running;
  bool get isPaused => status == FocusSessionStatus.paused;
  bool get isCancelled => status == FocusSessionStatus.cancelled;

  /// Elapsed duration formatted as M:SS or H:MM:SS
  String get formattedActualDuration {
    final minutes = actualDuration ~/ 60;
    final seconds = actualDuration % 60;
    if (minutes >= 60) {
      final hours = minutes ~/ 60;
      final remMinutes = minutes % 60;
      return '${hours}h ${remMinutes}m';
    }
    return '${minutes}m ${seconds}s';
  }

  FocusSession copyWith({
    String? id,
    String? userId,
    String? taskId,
    String? projectId,
    DateTime? startTime,
    DateTime? endTime,
    int? plannedDuration,
    int? actualDuration,
    FocusSessionStatus? status,
    int? interruptionCount,
    DateTime? createdAt,
    String? completionReason,
  }) {
    return FocusSession(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      taskId: taskId ?? this.taskId,
      projectId: projectId ?? this.projectId,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      plannedDuration: plannedDuration ?? this.plannedDuration,
      actualDuration: actualDuration ?? this.actualDuration,
      status: status ?? this.status,
      interruptionCount: interruptionCount ?? this.interruptionCount,
      createdAt: createdAt ?? this.createdAt,
      completionReason: completionReason ?? this.completionReason,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'taskId': taskId,
      'projectId': projectId,
      'startTime': startTime.millisecondsSinceEpoch,
      'endTime': endTime?.millisecondsSinceEpoch,
      'plannedDuration': plannedDuration,
      'actualDuration': actualDuration,
      'status': status.value,
      'interruptionCount': interruptionCount,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'completionReason': completionReason,
    };
  }

  factory FocusSession.fromMap(Map<String, dynamic> map) {
    return FocusSession(
      id: map['id'] as String,
      userId: map['userId'] as String? ?? 'anonymous',
      taskId: map['taskId'] as String?,
      projectId: map['projectId'] as String?,
      startTime: DateTime.fromMillisecondsSinceEpoch(map['startTime'] as int),
      endTime: map['endTime'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['endTime'] as int)
          : null,
      plannedDuration: (map['plannedDuration'] as num?)?.toInt() ?? 0,
      actualDuration: (map['actualDuration'] as num?)?.toInt() ?? 0,
      status: FocusSessionStatus.fromString(map['status'] as String? ?? 'completed'),
      interruptionCount: (map['interruptionCount'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      completionReason: map['completionReason'] as String?,
    );
  }
}
