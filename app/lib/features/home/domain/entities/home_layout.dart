import '../../../menu/domain/entities/app_feature.dart';
import '../../../notice/domain/entities/notice_category.dart';

/// 내 소식의 탭 하나. [category]가 있으면 그 분야에서 지금 신청할 수 있는 공지다. 값의 이름이 서버에 저장된다.
enum HomeTopic {
  forYou('추천'),

  /// 분야를 가리지 않고 지금 신청할 수 있는 공지. 거의 언제나 글이 있다.
  open('신청 중'),
  department('우리 학과'),
  freshman('챙길 일'),
  labs('연구실 모집'),
  internship('인턴십', NoticeCategory.internship),
  scholarship('장학금', NoticeCategory.scholarship),
  extracurricular('비교과', NoticeCategory.extracurricular),
  research('교내 연구', NoticeCategory.research),
  exchange('교환학생', NoticeCategory.exchange),
  startup('창업', NoticeCategory.startup),
  education('교육·자격증', NoticeCategory.education),
  academic('학사', NoticeCategory.academic),
  contest('공모전'),
  activity('대외활동');

  const HomeTopic(this.label, [this.category]);

  final String label;
  final NoticeCategory? category;
}

const maxTopics = 5;

/// 주제를 고를 때의 묶음.
const topicGroups = {
  '나에게 맞게': [HomeTopic.forYou, HomeTopic.open, HomeTopic.department, HomeTopic.freshman, HomeTopic.labs],
  '학교 공지': [
    HomeTopic.internship,
    HomeTopic.scholarship,
    HomeTopic.extracurricular,
    HomeTopic.research,
    HomeTopic.exchange,
    HomeTopic.startup,
    HomeTopic.education,
    HomeTopic.academic,
  ],
  '학교 밖': [HomeTopic.contest, HomeTopic.activity],
};

/// 순서를 바꾸거나 숨길 수 있는 홈의 구역. 맨 위의 오늘은 언제나 보인다. 값의 이름이 서버에 저장된다.
enum HomeArea {
  todos('오늘의 할 일', 'todos'),
  courses('과목 마감', 'classics'),
  news('내 소식', 'boards'),
  studentNews('학생 소식', 'studentNews'),
  shortcuts('바로가기', 'services'),
  community('커뮤니티', 'community'),
  events('지금 진행 중', 'map'),
  calendar('학사일정', 'timetable');

  const HomeArea(this.label, this._icon);

  final String label;
  final String _icon;

  String get icon => 'assets/icons/$_icon.svg';
}

const maxShortcuts = 6;

/// 추천 구성의 바탕. 대학원생을 알 수 있는 값이 없어 학생이 직접 고른다.
enum HomeStage {
  freshman(
    '1학년',
    [HomeTopic.freshman, HomeTopic.scholarship, HomeTopic.extracurricular],
    [
      AppFeature.map,
      AppFeature.promotions,
      AppFeature.cafeteria,
      AppFeature.clubs,
      AppFeature.timetable,
      AppFeature.services,
    ],
  ),
  middle(
    '2·3학년',
    [HomeTopic.department, HomeTopic.contest, HomeTopic.research],
    [
      AppFeature.timetable,
      AppFeature.promotions,
      AppFeature.reviews,
      AppFeature.exams,
      AppFeature.clubs,
      AppFeature.map,
    ],
  ),
  senior(
    '4학년',
    [HomeTopic.internship, HomeTopic.education, HomeTopic.activity],
    [
      AppFeature.timetable,
      AppFeature.promotions,
      AppFeature.reviews,
      AppFeature.map,
      AppFeature.cafeteria,
      AppFeature.services,
    ],
  ),
  graduate(
    '대학원생',
    [HomeTopic.labs, HomeTopic.research, HomeTopic.scholarship],
    [
      AppFeature.labs,
      AppFeature.promotions,
      AppFeature.graduate,
      AppFeature.classroom,
      AppFeature.cafeteria,
      AppFeature.map,
    ],
  );

  const HomeStage(this.label, this.topics, this.shortcuts);

  final String label;
  final List<HomeTopic> topics;
  final List<AppFeature> shortcuts;

  static HomeStage? ofGrade(String? grade) => switch (int.tryParse(grade?.trim() ?? '')) {
    1 => freshman,
    2 || 3 => middle,
    final year? when year >= 4 => senior,
    _ => null,
  };
}

/// 홈에 무엇을 어떤 순서로 보일지. [areas]에는 숨긴 구역도 제자리에 들어 있다.
class HomeLayout {
  const HomeLayout({required this.topics, required this.areas, required this.hidden, required this.shortcuts});

  /// 꾸미기 전의 구성. 관심 분야 둘을 앞에 두고 학년의 주제로 채운다. 학년을 모르면 [stage]가 null이다.
  factory HomeLayout.recommended(HomeStage? stage, List<NoticeCategory> interests) {
    final wanted = [for (final interest in interests) ?HomeTopic.values.asNameMap()[interest.name]];
    final topics = {
      ...wanted.take(2),
      ...?stage?.topics,
      if (stage == null) ...[HomeTopic.contest, HomeTopic.activity],
    };
    return HomeLayout(
      topics: [...topics.take(3), HomeTopic.forYou],
      areas: HomeArea.values,
      hidden: const {},
      shortcuts: stage?.shortcuts ?? homeShortcuts,
    );
  }

  /// 관심 분야를 고르지 않은 학생의 구성. 학년으로 짐작하지 않고 글이 많은 주제를 앞에 둔다.
  static const basic = HomeLayout(
    topics: [HomeTopic.open, HomeTopic.contest, HomeTopic.activity, HomeTopic.forYou],
    areas: HomeArea.values,
    hidden: {},
    shortcuts: homeShortcuts,
  );

  final List<HomeTopic> topics;
  final List<HomeArea> areas;
  final Set<HomeArea> hidden;
  final List<AppFeature> shortcuts;

  HomeLayout copyWith({
    List<HomeTopic>? topics,
    List<HomeArea>? areas,
    Set<HomeArea>? hidden,
    List<AppFeature>? shortcuts,
  }) => HomeLayout(
    topics: topics ?? this.topics,
    areas: areas ?? this.areas,
    hidden: hidden ?? this.hidden,
    shortcuts: shortcuts ?? this.shortcuts,
  );
}
