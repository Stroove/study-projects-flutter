typedef Json = Map<String, dynamic>;

class Project {
  Project.fromJson(Json json)
    : id = json['id'],
      title = json['title'],
      description = json['description'],
      ownerId = json['owner_id'],
      code = json['code'],
      taskCount = json['task_count'],
      doneCount = json['done_count'];
  final String id, title, description, ownerId, code;
  final int taskCount, doneCount;
}

class ProjectMember {
  ProjectMember.fromJson(Json json)
    : id = json['id'],
      projectId = json['project_id'],
      name = json['name'],
      email = json['email'];
  final String id, projectId, name, email;
}

class ProjectTask {
  ProjectTask.fromJson(Json json)
    : id = json['id'],
      projectId = json['project_id'],
      title = json['title'],
      description = json['description'],
      assigneeId = json['assignee_id'],
      assigneeName = json['assignee_name'],
      projectTitle = json['project_title'],
      due = json['due'],
      status = json['status'];
  final String id,
      projectId,
      title,
      description,
      assigneeId,
      assigneeName,
      projectTitle,
      due,
      status;
}

class AppNotification {
  AppNotification.fromJson(Json json)
    : id = json['id'],
      taskId = json['task_id'],
      title = json['title'],
      created = DateTime.parse(json['created']).toLocal(),
      seen = json['seen'] == 1;
  final String id, taskId, title;
  final DateTime created;
  final bool seen;
}

const taskStatuses = {
  'todo': 'К выполнению',
  'active': 'В работе',
  'done': 'Готово',
};
String displayDate(String value) {
  final date = DateTime.parse(value);
  return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
}
