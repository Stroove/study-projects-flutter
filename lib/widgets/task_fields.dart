import '../models/models.dart';
import '../services/session.dart';
import 'editor_page.dart';

List<EditorField> taskFields(
  Session session,
  String projectId, [
  ProjectTask? task,
]) => [
  EditorField('title', 'Название', initial: task?.title ?? ''),
  EditorField(
    'description',
    'Описание',
    initial: task?.description ?? '',
    multiline: true,
  ),
  EditorField(
    'assignee_id',
    'Исполнитель',
    initial: task?.assigneeId ?? session.userId,
    options: {
      for (final member in session.members.where(
        (member) => member.projectId == projectId,
      ))
        member.id: member.name,
    },
  ),
  EditorField(
    'due',
    'Срок',
    initial:
        task?.due ??
        DateTime.now()
            .add(const Duration(days: 7))
            .toIso8601String()
            .substring(0, 10),
    date: true,
  ),
];
