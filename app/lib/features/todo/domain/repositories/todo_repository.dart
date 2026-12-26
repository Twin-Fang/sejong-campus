import '../entities/todo.dart';

/// 날짜별 할 일. 실패하면 AppException을 던진다.
abstract interface class TodoRepository {
  Future<TodoDay> getDay(String day);

  /// [from]부터 [to]까지(한 번에 42일까지) 날짜마다의 수.
  Future<Map<String, TodoCount>> getCounts(String from, String to);

  Future<void> create(TodoInput input);

  /// 반복하는 할 일은 [day]부터 바뀌고 그 전의 기록은 그대로다.
  Future<void> update(String id, String day, TodoInput input);

  /// [following]이면 이 날부터 모두, 아니면 이 날만 지운다.
  Future<void> delete(String id, String day, {required bool following});

  Future<void> setDone(String id, String day, bool done);

  Future<TodoSetting> getSetting();

  Future<void> setShowsDeadlines(bool shows);

  Future<void> createCategory(String name, int tone);

  Future<void> updateCategory(TodoCategory category);

  Future<void> reorderCategories(List<String> ids);

  /// 그 분류의 할 일과 기록도 함께 지운다.
  Future<void> deleteCategory(String id);

  Future<List<TodoFriend>> getFriends();

  /// 친구가 공개한 분류만 준다.
  Future<List<FriendTodoGroup>> getFriendDay(String memberId, String day);

  Future<void> setCheered(String id, String day, bool cheered);
}
