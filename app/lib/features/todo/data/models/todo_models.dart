import '../../../auth/domain/entities/avatar.dart';
import '../../../course/data/models/course_models.dart';
import '../../domain/entities/todo.dart';

const _weekdays = ['SUNDAY', 'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY'];

/// 서버의 TodoDayResponse.
TodoDay todoDayFromJson(Map<String, dynamic> json) {
  final deadlines = json['deadlines'] as Map<String, dynamic>;
  return TodoDay(
    groups: _list(json['categories'], (row) => (category: _categoryFromJson(row), todos: _list(row['todos'], _todo))),
    connected: deadlines['connected'] as bool,
    showsDeadlines: deadlines['shown'] as bool,
    tasks: tasksFromJson(deadlines['tasks']),
    meets: _list(json['meets'], (row) {
      final time = row['time'] as Map<String, dynamic>;
      return (
        id: row['id'] as String,
        name: row['name'] as String,
        time: (
          date: time['date'] as String,
          startTime: time['startTime'] as String,
          endTime: time['endTime'] as String,
        ),
      );
    }),
  );
}

Todo _todo(Map<String, dynamic> json) => Todo(
  id: json['id'] as String,
  content: json['content'] as String,
  repeatDays: {for (final day in json['repeatDays'] as List) _weekdays.indexOf(day as String)},
  done: json['done'] as bool,
  cheerCount: json['cheerCount'] as int,
);

TodoCategory _categoryFromJson(Map<String, dynamic> json) => TodoCategory(
  id: json['id'] as String,
  name: json['name'] as String,
  tone: json['tone'] as int,
  friendsVisible: json['friendsVisible'] as bool,
);

/// 서버의 TodoCountResponse.
Map<String, TodoCount> countsFromJson(List<dynamic> rows) => {
  for (final row in rows.cast<Map<String, dynamic>>())
    row['date'] as String: (total: row['total'] as int, done: row['done'] as int),
};

/// 서버의 TodoSettingResponse.
TodoSetting settingFromJson(Map<String, dynamic> json) => (
  categories: _list(json['categories'], _categoryFromJson),
  showsDeadlines: json['showDeadlines'] as bool,
  connected: json['connected'] as bool,
);

/// 서버의 TodoFriendResponse.
List<TodoFriend> todoFriendsFromJson(List<dynamic> rows) => _list(
  rows,
  (row) => (
    memberId: row['memberId'] as String,
    name: row['name'] as String,
    avatar: faceOf(row['avatar'], row['photoUrl']),
    doneCount: row['doneCount'] as int,
  ),
);

/// 서버의 FriendTodoDayResponse.
List<FriendTodoGroup> friendDayFromJson(Map<String, dynamic> json) => _list(
  json['categories'],
  (row) => (
    name: row['name'] as String,
    tone: row['tone'] as int,
    todos: _list(
      row['todos'],
      (todo) => (
        id: todo['id'] as String,
        content: todo['content'] as String,
        done: todo['done'] as bool,
        cheered: todo['cheered'] as bool,
      ),
    ),
  ),
);

/// 서버의 TodoRequest.
Map<String, Object?> todoToJson(TodoInput input) => {
  'content': input.content,
  'categoryId': input.categoryId,
  'date': input.date,
  'repeatDays': [for (final day in input.repeatDays) _weekdays[day]],
};

List<T> _list<T>(Object? rows, T Function(Map<String, dynamic> json) read) => [
  for (final row in (rows! as List).cast<Map<String, dynamic>>()) read(row),
];
