import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/todo.dart';
import '../../domain/repositories/todo_repository.dart';
import '../datasources/todo_remote_data_source.dart';
import '../models/todo_models.dart';

class TodoRepositoryImpl implements TodoRepository {
  const TodoRepositoryImpl(this._remote);

  final TodoRemoteDataSource _remote;

  @override
  Future<TodoDay> getDay(String day) => guardRequest(() async => todoDayFromJson(await _remote.get('/days/$day')));

  @override
  Future<Map<String, TodoCount>> getCounts(String from, String to) =>
      guardRequest(() async => countsFromJson(await _remote.getRows('/days?from=$from&to=$to')));

  @override
  Future<void> create(TodoInput input) => guardRequest(() => _remote.post('', todoToJson(input)));

  @override
  Future<void> update(String id, String day, TodoInput input) =>
      guardRequest(() => _remote.put('/$id/days/$day', todoToJson(input)));

  @override
  Future<void> delete(String id, String day, {required bool following}) =>
      guardRequest(() => _remote.delete('/$id/days/$day?scope=${following ? 'FOLLOWING' : 'DAY'}'));

  @override
  Future<void> setDone(String id, String day, bool done) => _mark('/$id/days/$day/done', done);

  @override
  Future<TodoSetting> getSetting() => guardRequest(() async => settingFromJson(await _remote.get('/settings')));

  @override
  Future<void> setShowsDeadlines(bool shows) => guardRequest(() => _remote.put('/settings', {'showDeadlines': shows}));

  @override
  Future<void> createCategory(String name, int tone) =>
      guardRequest(() => _remote.post('/categories', {'name': name, 'tone': tone, 'friendsVisible': false}));

  @override
  Future<void> updateCategory(TodoCategory category) => guardRequest(
    () => _remote.put('/categories/${category.id}', {
      'name': category.name,
      'tone': category.tone,
      'friendsVisible': category.friendsVisible,
    }),
  );

  @override
  Future<void> reorderCategories(List<String> ids) =>
      guardRequest(() => _remote.put('/categories/order', {'categoryIds': ids}));

  @override
  Future<void> deleteCategory(String id) => guardRequest(() => _remote.delete('/categories/$id'));

  @override
  Future<List<TodoFriend>> getFriends() =>
      guardRequest(() async => todoFriendsFromJson(await _remote.getRows('/friends')));

  @override
  Future<List<FriendTodoGroup>> getFriendDay(String memberId, String day) =>
      guardRequest(() async => friendDayFromJson(await _remote.get('/friends/$memberId/days/$day')));

  @override
  Future<void> setCheered(String id, String day, bool cheered) => _mark('/$id/days/$day/cheer', cheered);

  Future<void> _mark(String path, bool on) => guardRequest(() => on ? _remote.put(path) : _remote.delete(path));
}
