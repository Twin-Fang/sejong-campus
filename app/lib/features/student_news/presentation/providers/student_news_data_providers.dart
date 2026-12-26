import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../domain/entities/student_news.dart';
import '../../domain/repositories/student_news_repository.dart';
import '../../student_news_providers.dart';

/// 로그인이 바뀌면 다시 받는다.
StudentNewsRepository _repository(Ref ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(studentNewsRepositoryProvider);
}

/// 지금 하는 것과 곧 하는 것. 로그인 전이면 비어 있다.
final studentNewsListProvider = FutureProvider.autoDispose<List<StudentNews>>(
  (ref) => ref.watch(sessionTokenProvider) == null ? const <StudentNews>[] : _repository(ref).getLive(),
);

final savedStudentNewsProvider = FutureProvider.autoDispose<List<StudentNews>>((ref) => _repository(ref).getSaved());

final studentNewsProvider = FutureProvider.autoDispose.family<StudentNews, String>(
  (ref, id) => _repository(ref).getOne(id),
);

final myStudentNewsListProvider = FutureProvider.autoDispose<List<MyStudentNews>>((ref) => _repository(ref).getMine());

final myStudentNewsProvider = FutureProvider.autoDispose.family<MyStudentNews, String>(
  (ref, id) => _repository(ref).getMyOne(id),
);

/// 소식을 올리거나 고치거나 내린 뒤에 부른다.
void refreshStudentNews(ProviderContainer container) {
  container
    ..invalidate(studentNewsListProvider)
    ..invalidate(savedStudentNewsProvider)
    ..invalidate(studentNewsProvider)
    ..invalidate(myStudentNewsListProvider)
    ..invalidate(myStudentNewsProvider);
}
