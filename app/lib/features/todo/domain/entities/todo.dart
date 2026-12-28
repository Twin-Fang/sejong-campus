import '../../../auth/domain/entities/avatar.dart';
import '../../../course/domain/entities/course.dart';
import '../../../meet/domain/entities/meet.dart';

/// 서버의 한도와 같다.
const maxTodoContent = 100;
const maxCategoryName = 20;
const maxCategories = 20;

/// 할 일을 나누는 분류. [tone]은 웹과 함께 쓰는 색 번호다.
class TodoCategory {
  const TodoCategory({required this.id, required this.name, required this.tone, required this.friendsVisible});

  final String id;
  final String name;
  final int tone;
  final bool friendsVisible;
}

/// 하루의 할 일 하나. 반복하는 것은 id 하나가 여러 날에 있다.
class Todo {
  const Todo({
    required this.id,
    required this.content,
    required this.repeatDays,
    required this.done,
    required this.cheerCount,
  });

  final String id;
  final String content;

  /// 되풀이하는 요일. 일요일이 0이고, 비어 있으면 한 번만 한다.
  final Set<int> repeatDays;
  final bool done;
  final int cheerCount;

  Todo withDone(bool done) =>
      Todo(id: id, content: content, repeatDays: repeatDays, done: done, cheerCount: cheerCount);
}

typedef TodoGroup = ({TodoCategory category, List<Todo> todos});

/// 이 날로 정한 약속.
typedef TodoMeet = ({String id, String name, MeetTime time});

typedef TodoCount = ({int total, int done});

/// 내 하루. 날짜는 "2026-12-26" 꼴의 한국 날짜다.
class TodoDay {
  const TodoDay({
    required this.groups,
    required this.connected,
    required this.showsDeadlines,
    required this.tasks,
    required this.meets,
  });

  /// 할 일이 없는 분류도 들어 있다.
  final List<TodoGroup> groups;

  /// 집현캠퍼스를 연결했는지와 마감을 보기로 했는지.
  final bool connected;
  final bool showsDeadlines;

  /// 이 날 마감하는 과제와 영상.
  final List<CourseTask> tasks;
  final List<TodoMeet> meets;

  /// 약속은 체크하는 일이 아니라서 세지 않는다.
  TodoCount get count {
    final done = [
      for (final group in groups)
        for (final todo in group.todos) todo.done,
      for (final task in tasks) task.done == true,
    ];
    return (total: done.length, done: done.where((it) => it).length);
  }

  TodoDay withDone(String id, bool done) => TodoDay(
    groups: [
      for (final group in groups)
        (category: group.category, todos: [for (final todo in group.todos) todo.id == id ? todo.withDone(done) : todo]),
    ],
    connected: connected,
    showsDeadlines: showsDeadlines,
    tasks: tasks,
    meets: meets,
  );
}

typedef TodoInput = ({String content, String categoryId, String date, Set<int> repeatDays});

typedef TodoSetting = ({List<TodoCategory> categories, bool showsDeadlines, bool connected});

/// [doneCount]는 친구에게 공개한 할 일 가운데 오늘 한 수다.
typedef TodoFriend = ({String memberId, String name, ProfileFace avatar, int doneCount});

/// [cheered]는 내가 응원했는지다.
typedef FriendTodo = ({String id, String content, bool done, bool cheered});

typedef FriendTodoGroup = ({String name, int tone, List<FriendTodo> todos});
