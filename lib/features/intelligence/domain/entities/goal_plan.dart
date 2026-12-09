class GoalPlanItem {
  final String title;
  final String description;
  final double targetValue;
  final String unit;
  final DateTime deadline;

  const GoalPlanItem({
    required this.title,
    required this.description,
    required this.targetValue,
    required this.unit,
    required this.deadline,
  });

  factory GoalPlanItem.fromJson(Map<String, dynamic> json, DateTime defaultDeadline) {
    DateTime parsedDeadline = defaultDeadline;
    if (json['deadline'] != null) {
      try {
        parsedDeadline = DateTime.parse(json['deadline'].toString());
      } catch (_) {
        parsedDeadline = defaultDeadline;
      }
    }

    return GoalPlanItem(
      title: json['title'] as String? ?? 'Untitled Milestone',
      description: json['description'] as String? ?? '',
      targetValue: (json['targetValue'] as num?)?.toDouble() ?? 100.0,
      unit: json['unit'] as String? ?? '%',
      deadline: parsedDeadline,
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'targetValue': targetValue,
    'unit': unit,
    'deadline': deadline.toIso8601String(),
  };
}

class ProjectPlanItem {
  final String tempId;
  final String name;
  final String description;
  final String category;
  final String priority;
  final DateTime startDate;
  final DateTime deadline;

  const ProjectPlanItem({
    required this.tempId,
    required this.name,
    required this.description,
    required this.category,
    required this.priority,
    required this.startDate,
    required this.deadline,
  });

  factory ProjectPlanItem.fromJson(
    Map<String, dynamic> json,
    int index,
    DateTime defaultStart,
    DateTime defaultDeadline,
  ) {
    DateTime start = defaultStart;
    DateTime end = defaultDeadline;

    if (json['startDate'] != null) {
      try {
        start = DateTime.parse(json['startDate'].toString());
      } catch (_) {
        start = defaultStart;
      }
    }

    if (json['deadline'] != null) {
      try {
        end = DateTime.parse(json['deadline'].toString());
      } catch (_) {
        end = defaultDeadline;
      }
    }

    final rawPriority = (json['priority'] as String? ?? 'medium').toLowerCase();
    final validPriority = (rawPriority == 'high' || rawPriority == 'low') ? rawPriority : 'medium';

    return ProjectPlanItem(
      tempId: json['tempId'] as String? ?? 'proj_$index',
      name: json['name'] as String? ?? 'Project #$index',
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? 'Engineering',
      priority: validPriority,
      startDate: start,
      deadline: end.isAfter(start) ? end : start.add(const Duration(days: 30)),
    );
  }

  Map<String, dynamic> toJson() => {
    'tempId': tempId,
    'name': name,
    'description': description,
    'category': category,
    'priority': priority,
    'startDate': startDate.toIso8601String(),
    'deadline': deadline.toIso8601String(),
  };
}

class TaskPlanItem {
  final String projectTempId;
  final String title;
  final String description;
  final String priority;
  final DateTime dueDate;
  final int estimatedDurationMinutes;

  const TaskPlanItem({
    required this.projectTempId,
    required this.title,
    required this.description,
    required this.priority,
    required this.dueDate,
    this.estimatedDurationMinutes = 60,
  });

  factory TaskPlanItem.fromJson(Map<String, dynamic> json, DateTime defaultDue) {
    DateTime due = defaultDue;
    if (json['dueDate'] != null) {
      try {
        due = DateTime.parse(json['dueDate'].toString());
      } catch (_) {
        due = defaultDue;
      }
    }

    final rawPriority = (json['priority'] as String? ?? 'medium').toLowerCase();
    final validPriority = (rawPriority == 'high' || rawPriority == 'low') ? rawPriority : 'medium';

    return TaskPlanItem(
      projectTempId: json['projectTempId'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled Task',
      description: json['description'] as String? ?? '',
      priority: validPriority,
      dueDate: due,
      estimatedDurationMinutes: (json['estimatedDurationMinutes'] as num?)?.toInt() ?? 60,
    );
  }

  Map<String, dynamic> toJson() => {
    'projectTempId': projectTempId,
    'title': title,
    'description': description,
    'priority': priority,
    'dueDate': dueDate.toIso8601String(),
    'estimatedDurationMinutes': estimatedDurationMinutes,
  };
}

class NotePlanItem {
  final String title;
  final String content;
  final String category;
  final String tags;

  const NotePlanItem({
    required this.title,
    required this.content,
    required this.category,
    required this.tags,
  });

  factory NotePlanItem.fromJson(Map<String, dynamic> json) {
    return NotePlanItem(
      title: json['title'] as String? ?? 'Reference Note',
      content: json['content'] as String? ?? '',
      category: json['category'] as String? ?? 'Study Notes',
      tags: json['tags'] as String? ?? 'ai, engineering',
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'content': content,
    'category': category,
    'tags': tags,
  };
}

class EventPlanItem {
  final String title;
  final String description;
  final DateTime startTime;
  final DateTime endTime;
  final String location;
  final String? taskTempId;

  const EventPlanItem({
    required this.title,
    required this.description,
    required this.startTime,
    required this.endTime,
    this.location = 'Study Desk',
    this.taskTempId,
  });

  factory EventPlanItem.fromJson(Map<String, dynamic> json, DateTime defaultStart) {
    DateTime start = defaultStart;
    DateTime end = defaultStart.add(const Duration(hours: 2));

    if (json['startTime'] != null) {
      try {
        start = DateTime.parse(json['startTime'].toString());
      } catch (_) {
        start = defaultStart;
      }
    }
    if (json['endTime'] != null) {
      try {
        end = DateTime.parse(json['endTime'].toString());
      } catch (_) {
        end = start.add(const Duration(hours: 2));
      }
    }

    return EventPlanItem(
      title: json['title'] as String? ?? 'Study Session',
      description: json['description'] as String? ?? '',
      startTime: start,
      endTime: end.isAfter(start) ? end : start.add(const Duration(hours: 2)),
      location: json['location'] as String? ?? 'Study Desk',
      taskTempId: json['taskTempId'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'description': description,
    'startTime': startTime.toIso8601String(),
    'endTime': endTime.toIso8601String(),
    'location': location,
    if (taskTempId != null) 'taskTempId': taskTempId,
  };
}

class GoalPlan {
  final String roadmapTitle;
  final String summary;
  final int durationMonths;
  final int dailyCommitmentMinutes;
  final List<GoalPlanItem> goals;
  final List<ProjectPlanItem> projects;
  final List<TaskPlanItem> tasks;
  final List<NotePlanItem> notes;
  final List<EventPlanItem> events;

  const GoalPlan({
    required this.roadmapTitle,
    required this.summary,
    required this.durationMonths,
    required this.dailyCommitmentMinutes,
    required this.goals,
    required this.projects,
    required this.tasks,
    required this.notes,
    this.events = const [],
  });

  factory GoalPlan.fromJson(Map<String, dynamic> json, {DateTime? referenceNow}) {
    final now = referenceNow ?? DateTime.now();
    final durationMonths = (json['durationMonths'] as num?)?.toInt() ?? 12;
    final defaultDeadline = now.add(Duration(days: durationMonths * 30));

    final rawGoals = json['goals'] as List? ?? [];
    final goals = <GoalPlanItem>[];
    for (final g in rawGoals) {
      if (g is Map<String, dynamic>) {
        goals.add(GoalPlanItem.fromJson(g, defaultDeadline));
      }
    }

    final rawProjects = json['projects'] as List? ?? [];
    final projects = <ProjectPlanItem>[];
    int projIdx = 1;
    for (final p in rawProjects) {
      if (p is Map<String, dynamic>) {
        projects.add(ProjectPlanItem.fromJson(p, projIdx++, now, defaultDeadline));
      }
    }

    final rawTasks = json['tasks'] as List? ?? [];
    final tasks = <TaskPlanItem>[];
    for (final t in rawTasks) {
      if (t is Map<String, dynamic>) {
        tasks.add(TaskPlanItem.fromJson(t, now.add(const Duration(days: 7))));
      }
    }

    final rawNotes = json['notes'] as List? ?? [];
    final notes = <NotePlanItem>[];
    for (final n in rawNotes) {
      if (n is Map<String, dynamic>) {
        notes.add(NotePlanItem.fromJson(n));
      }
    }

    final rawEvents = json['events'] as List? ?? [];
    final events = <EventPlanItem>[];
    for (final e in rawEvents) {
      if (e is Map<String, dynamic>) {
        events.add(EventPlanItem.fromJson(e, now.add(const Duration(days: 1))));
      }
    }

    return GoalPlan(
      roadmapTitle: json['roadmapTitle'] as String? ?? 'Execution Roadmap',
      summary: json['summary'] as String? ?? 'Customized goal-to-execution plan.',
      durationMonths: durationMonths,
      dailyCommitmentMinutes: (json['dailyCommitmentMinutes'] as num?)?.toInt() ?? 120,
      goals: goals,
      projects: projects,
      tasks: tasks,
      notes: notes,
      events: events,
    );
  }

  Map<String, dynamic> toJson() => {
    'roadmapTitle': roadmapTitle,
    'summary': summary,
    'durationMonths': durationMonths,
    'dailyCommitmentMinutes': dailyCommitmentMinutes,
    'goals': goals.map((g) => g.toJson()).toList(),
    'projects': projects.map((p) => p.toJson()).toList(),
    'tasks': tasks.map((t) => t.toJson()).toList(),
    'notes': notes.map((n) => n.toJson()).toList(),
    'events': events.map((e) => e.toJson()).toList(),
  };
}
