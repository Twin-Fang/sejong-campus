import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/domain/entities/me.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../domain/entities/home_data.dart';
import '../../domain/entities/home_layout.dart';
import '../../home_providers.dart';

/// 내 학과. 로그인하지 않았거나 내 정보를 못 읽어도 공개 공지는 보인다.
final _majorProvider = FutureProvider.autoDispose<String?>((ref) async {
  try {
    return (await ref.watch(meProvider.future))?.major;
  } catch (_) {
    return null;
  }
});

final upcomingProvider = FutureProvider.autoDispose<List<UpcomingNotice>>(
  (ref) => ref.watch(homeRepositoryProvider).getUpcoming(),
);

/// 지금 진행 중인 행사. 날짜만 있는 시작일은 그날 0시부터다.
final eventsNowProvider = FutureProvider.autoDispose<List<CampusEvent>>((ref) async {
  final events = await ref.watch(homeRepositoryProvider).getCampusEvents();
  final now = seoulNow().toIso8601String().substring(0, 16);
  return [
    for (final e in events)
      if (e.buildings.isNotEmpty && e.start.compareTo(now) <= 0) e,
  ];
});

final scheduleProvider = FutureProvider.autoDispose<List<ScheduleRow>>(
  (ref) => ref.watch(homeRepositoryProvider).getSchedule(),
);

typedef OpenList = ({OpenPage page, Map<NoticeCategory, int> counts, NoticeCategory? category});

final openListProvider = AsyncNotifierProvider.autoDispose<OpenListNotifier, OpenList>(OpenListNotifier.new);

class OpenListNotifier extends AsyncNotifier<OpenList> {
  String? _major;
  NoticeCategory? _category;
  int _loaded = 1;
  // 분야를 빠르게 바꾸면 늦게 온 앞의 응답은 버린다
  int _turn = 0;

  @override
  Future<OpenList> build() async {
    final turn = ++_turn;
    final repository = ref.watch(homeRepositoryProvider);
    final major = await ref.watch(_majorProvider.future);
    final counts = await repository.getOpenCategories(major);
    // 다시 받아도 고른 분야와 펼친 만큼은 그대로다. 학과가 바뀌었거나 그 분야가 비었으면 처음부터다
    if (major != _major || (_category != null && (counts[_category] ?? 0) == 0)) {
      _category = null;
      _loaded = 1;
    }
    _major = major;
    final category = _category;
    var page = await repository.getOpenPage(page: 0, category: category, department: major);
    for (var next = 1; next < _loaded; next++) {
      final more = await repository.getOpenPage(page: next, category: category, department: major);
      page = OpenPage([...page.rows, ...more.rows], more.total);
    }
    // 받는 사이에 분야를 골랐으면 그것을 둔다
    if (turn != _turn && state.hasValue) return state.requireValue;
    return (page: page, counts: counts, category: category);
  }

  /// 분야를 고른다. [more]면 고른 분야의 다음 쪽을 이어 붙인다. 실패하면 AppException을 던지고 목록은 그대로다.
  Future<void> load(NoticeCategory? category, {bool more = false}) async {
    final turn = ++_turn;
    final before = state.requireValue;
    final next = await ref
        .read(homeRepositoryProvider)
        .getOpenPage(page: more ? _loaded : 0, category: category, department: _major);
    if (!ref.mounted || turn != _turn) return;
    _loaded = more ? _loaded + 1 : 1;
    _category = category;
    state = AsyncData((
      page: more ? OpenPage([...before.page.rows, ...next.rows], next.total) : next,
      counts: before.counts,
      category: category,
    ));
  }
}

// 아래는 학생의 값이다. meProvider를 보므로 로그인이나 관심 분야가 바뀌면 다시 받는다

Future<T> _forStudent<T>(Ref ref, T none, Future<T> Function(Me me) load) async {
  final me = await ref.watch(meProvider.future);
  return me == null ? none : load(me);
}

final recommendationsProvider = FutureProvider.autoDispose<List<Recommendation>>(
  (ref) => _forStudent(ref, const [], (_) => ref.read(homeRepositoryProvider).getRecommendations()),
);

/// 공모전과 대외활동은 늦거나 실패할 수 있어 서로 따로 받는다.
final picksProvider = FutureProvider.autoDispose.family<List<ContestPick>, PickKind>(
  (ref, kind) => _forStudent(ref, const [], (_) => ref.read(homeRepositoryProvider).getPicks(kind)),
);

/// 내 소식의 한 주제에서 지금 신청할 수 있는 공지. 분야가 있는 주제, 신청 중, 우리 학과가 쓴다.
final topicNoticesProvider = FutureProvider.autoDispose.family<List<Notice>, HomeTopic>(
  (ref, topic) => _forStudent(ref, const [], (me) async {
    final page = await ref
        .read(homeRepositoryProvider)
        .getOpenPage(
          page: 0,
          category: topic.category,
          department: me.major,
          departmentOnly: topic == HomeTopic.department,
        );
    return page.rows;
  }),
);

final labRecruitsProvider = FutureProvider.autoDispose<List<LabRecruit>>(
  (ref) => _forStudent(ref, const [], (_) => ref.read(homeRepositoryProvider).getLabRecruits()),
);

/// 내 홈의 구성. 꾸미지 않았으면 학년과 관심 분야로 정하고, 관심 분야가 없으면 기본 구성이다. 내 정보를 처음 받는 동안에는 null이다.
final homeLayoutProvider = Provider.autoDispose<HomeLayout?>((ref) {
  final student = ref.watch(meProvider);
  if (student.isReloading || (student.isLoading && !student.hasValue)) return null;
  final me = student.value;
  if (me?.homeLayout case final layout?) return layout;
  if (me == null || me.interests.isEmpty) return HomeLayout.basic;
  return HomeLayout.recommended(HomeStage.ofGrade(me.grade), me.interests);
});
