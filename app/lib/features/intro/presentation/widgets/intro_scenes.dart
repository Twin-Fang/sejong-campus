import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../community/domain/entities/post.dart';
import '../../../community/presentation/widgets/post_row.dart';
import '../../../knowledge/domain/entities/knowledge.dart';
import '../../../knowledge/domain/entities/knowledge_board.dart';
import '../../../knowledge/presentation/providers/knowledge_provider.dart';
import '../../../knowledge/presentation/widgets/knowledge_graph.dart';
import '../../../gather/domain/entities/gathering.dart';
import '../../../gather/presentation/widgets/gather_rows.dart';
import '../../../market/domain/entities/market_item.dart';
import '../../../market/presentation/widgets/item_rows.dart';
import '../../../me/domain/entities/academic.dart';
import '../../../me/presentation/widgets/timetable_grid.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../../notice/domain/entities/notice_detail.dart';
import '../../../search/domain/entities/search_answer.dart';
import '../../../search/presentation/widgets/answer_view.dart';
import 'previews.dart';

// 첫 소개의 장면. 앱의 진짜 화면 조각에 예시 자료를 넣어 그린다. 장면마다 정해진 크기의 그림판에 놓고
// 화면에 맞춰 통째로 줄이거나 키운다.

/// 장면의 그림판 크기. 내 브레인만 더 크다.
const sceneSize = Size(371, 400);
const brainSceneSize = Size(411, 510);

/// [period]마다 되풀이한다. [builder]는 한 바퀴 안의 때를 밀리초로 받는다.
/// 동작 줄이기를 켰으면 [still]의 모습으로 멈춘다.
class _Loop extends StatefulWidget {
  const _Loop({required this.period, required this.still, required this.builder});

  final Duration period;
  final double still;
  final Widget Function(BuildContext context, double t) builder;

  @override
  State<_Loop> createState() => _LoopState();
}

class _LoopState extends State<_Loop> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: widget.period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.of(context, widget.period) == Duration.zero) {
      _time.value = widget.still / widget.period.inMilliseconds;
    } else if (!_time.isAnimating) {
      _time.repeat();
    }
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _time,
    builder: (context, _) => widget.builder(context, _time.value * widget.period.inMilliseconds),
  );
}

/// [from]밀리초부터 [span] 동안 0에서 1로 간다.
double _go(double t, double from, [double span = 400]) => AppMotion.enter.transform(((t - from) / span).clamp(0, 1));

/// [value]가 0이면 [from]만큼 비켜 있고 보이지 않는다.
Widget _show(double value, Widget child, {Offset from = const Offset(0, 40)}) => Opacity(
  opacity: value,
  child: Transform.translate(offset: from * (1 - value), child: child),
);

Widget _card(BuildContext context, Widget child, {EdgeInsets padding = EdgeInsets.zero}) => Container(
  padding: padding,
  clipBehavior: Clip.hardEdge,
  decoration: BoxDecoration(
    color: context.colors.bgFloating,
    border: Border.all(color: context.colors.strokeWeak),
    borderRadius: BorderRadius.circular(AppRadius.r4),
  ),
  child: child,
);

/// 흩어진 공지가 모여 출처가 있는 답이 된다.
class AskScene extends StatelessWidget {
  const AskScene({super.key});

  static const _notes = [
    ('포털', Offset(20, 30), -8.0),
    ('학과', Offset(135, 0), 5.0),
    ('두드림', Offset(252, 36), 9.0),
    ('장학', Offset(34, 150), 6.0),
    ('도서관', Offset(238, 160), -7.0),
  ];
  static const _source = SearchSource(
    sid: '1',
    title: '국가장학금 2차 신청 안내',
    url: '',
    expired: false,
    documentId: '1',
    category: NoticeCategory.scholarship,
    description: null,
  );
  static const _answer = SearchAnswer(
    status: AnswerStatus.answered,
    listReason: ListReason.dailyLimit,
    sentences: [
      AnswerSentence(text: '국가장학금 2차 신청은 금요일 오후 6시에 마감돼요.', sources: ['1']),
    ],
    nextAction: '',
    sources: [_source],
    steps: [],
    searched: [],
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bar = context.colors.strokeWeak;
    return _Loop(
      period: AppMotion.introAsk,
      still: 4000,
      builder: (context, t) {
        final leave = 1 - _go(t, 5300, 300);
        return Opacity(
          opacity: leave,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (final (index, (label, at, angle)) in _notes.indexed)
                () {
                  final gone = _go(t, 500 + index * 110, 600);
                  final place = Offset.lerp(at, const Offset(60, 420), gone)!;
                  return Positioned(
                    left: place.dx,
                    top: place.dy,
                    child: Opacity(
                      opacity: _go(t, 0, 300) * (1 - gone),
                      child: Transform.rotate(
                        angle: angle * pi / 180 * (1 + gone * 5),
                        child: Transform.scale(
                          scale: 1 - .92 * gone,
                          child: SizedBox(
                            width: 96,
                            height: 76,
                            child: _card(
                              context,
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: AppSpace.s8,
                                children: [
                                  Text(label, style: textTheme.labelLarge),
                                  Container(width: 68, height: 6, color: bar),
                                  Container(width: 46, height: 6, color: bar),
                                ],
                              ),
                              padding: const EdgeInsets.all(AppSpace.s10),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }(),
              Positioned(
                top: 14,
                right: 0,
                child: _show(
                  _go(t, 1200),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s10),
                    decoration: BoxDecoration(
                      color: context.colors.bgNeutralWeak,
                      borderRadius: BorderRadius.circular(AppRadius.bubble),
                    ),
                    child: Text('장학금 언제까지야?', style: textTheme.bodyLarge),
                  ),
                ),
              ),
              Positioned(top: 82, left: 0, right: 0, child: _show(_go(t, 1700), const AnswerView(answer: _answer))),
            ],
          ),
        );
      },
    );
  }
}

/// 시간표에 수업이 하나씩 들어간다.
class TimetableScene extends StatelessWidget {
  const TimetableScene({super.key});

  static CurrentCourse _lesson(String name, String day, String start, String end, String room) =>
      (name: name, credits: 3, slots: [(day: day, start: start, end: end, room: room)]);

  static final _courses = [
    _lesson('자료구조', '월', '09:00', '10:30', '센B201'),
    _lesson('운영체제', '화', '10:30', '12:00', '광304'),
    _lesson('자료구조', '수', '09:00', '10:30', '센B201'),
    _lesson('운영체제', '목', '10:30', '12:00', '광304'),
    _lesson('영어회화', '금', '09:30', '11:30', '집101'),
  ];

  @override
  Widget build(BuildContext context) => _Loop(
    period: AppMotion.introTimetable,
    still: 3000,
    builder: (context, t) {
      final shown = ((t - 300) / 380).floor().clamp(0, _courses.length);
      return Center(
        child: _card(
          context,
          // 시간표가 남는 높이까지 늘어나지 않게 한다
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: AppMotion.fast,
                child: TimetableGrid(key: ValueKey(shown), courses: _courses.take(shown).toList(), until: 12),
              ),
            ],
          ),
          padding: const EdgeInsets.all(AppSpace.s10),
        ),
      );
    },
  );
}

/// 카드 두 장이 양옆에서 들어온다.
class _TwoCards extends StatelessWidget {
  const _TwoCards({required this.first, required this.second, this.badge = false});

  final Widget first;
  final Widget second;

  /// 첫 카드에 새 답이 달린 표시.
  final bool badge;

  @override
  Widget build(BuildContext context) => _Loop(
    period: AppMotion.introCards,
    still: 3000,
    builder: (context, t) {
      final pop = _go(t, 2000, 300) * (1 - _go(t, 2900, 300));
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s12,
              children: [
                _show(_go(t, 300, 500), _card(context, first), from: const Offset(-60, 0)),
                _show(_go(t, 1000, 500), _card(context, second), from: const Offset(60, 0)),
              ],
            ),
          ),
          if (badge)
            Positioned(
              top: 46,
              right: AppSpace.s24,
              child: _show(
                pop,
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(color: context.colors.fgBrand, shape: const CircleBorder()),
                  child: Text(
                    '+1',
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: AppColors.onSolid, fontWeight: AppFont.bold),
                  ),
                ),
                from: const Offset(0, 30),
              ),
            ),
        ],
      );
    },
  );
}

class JoinScene extends StatelessWidget {
  const JoinScene({super.key});

  static Widget _post(String id, String title, String preview, int likes, int comments, Duration ago) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
    child: PostRow(
      post: PostSummary(
        id: id,
        boardId: 'free',
        boardName: '자유',
        title: title,
        preview: preview,
        author: '22학번 컴퓨터공학과 익명',
        likeCount: likes,
        commentCount: comments,
        fileCount: 0,
        imageId: null,
        createdAt: DateTime.now().subtract(ago),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => _TwoCards(
    badge: true,
    first: _post('1', '밴드 같이 할 사람?', '드럼 구해요. 초보도 좋아요.', 12, 5, const Duration(minutes: 5)),
    second: _post('2', '시험 기간 열람실 자리', '지금 3층에 자리 많아요.', 8, 2, const Duration(hours: 1)),
  );
}

class MarketScene extends StatelessWidget {
  const MarketScene({super.key});

  static MarketItem _item(
    String title, {
    required MarketType type,
    required int price,
    required DateTime now,
    int? capacity,
    int joined = 0,
    DateTime? deadline,
  }) => MarketItem(
    id: title,
    type: type,
    title: title,
    course: '',
    price: price,
    condition: '',
    brandNew: false,
    place: '학생회관',
    status: SaleStatus.onSale,
    author: '김*현',
    createdAt: now.subtract(const Duration(hours: 2)),
    category: type == MarketType.usedGoods ? ItemCategory.book : null,
    capacity: capacity,
    participantCount: joined,
    deadline: deadline,
    closed: false,
    joined: false,
    selected: false,
  );

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return _TwoCards(
      first: Padding(
        padding: const EdgeInsets.all(AppSpace.s12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s12,
          children: [
            for (final (title, price) in [('자료구조 전공 책', 8000), ('운영체제 10판', 15000)])
              Expanded(
                child: SaleCard(_item(title, type: MarketType.usedGoods, price: price, now: now)),
              ),
          ],
        ),
      ),
      second: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
        child: GatherRow(
          Gathering(
            id: 'meal',
            type: GatherType.meal,
            title: '점심 같이 먹어요',
            author: '김*현',
            createdAt: now,
            isApproval: false,
            capacity: 3,
            participantCount: 2,
            applicantCount: 0,
            deadline: DateTime(now.year, now.month, now.day, 12, 30),
            place: '학생회관',
            isFinished: false,
            isClosed: false,
            isMine: false,
            isJoined: false,
            isApplied: false,
            isRemoved: false,
            isSectionOnly: false,
            roles: const [],
          ),
        ),
      ),
    );
  }
}

/// 내 브레인을 보는 방법이 돌아가며 바뀐다.
class BrainScene extends StatefulWidget {
  const BrainScene({super.key});

  @override
  State<BrainScene> createState() => _BrainSceneState();
}

const _brainViews = [(Lens.interest, Shape.net), (Lens.fit, Shape.net), (Lens.docs, Shape.col), (Lens.due, Shape.col)];

class _BrainSceneState extends State<BrainScene> {
  final _now = DateTime.now();
  Timer? _timer;
  int _at = 0;

  // (번호, 이름, 분야, 마감까지 남은 날, 판정, 모르는 조건, 낼 서류)
  static const _rows = [
    ('1', '국가장학금', NoticeCategory.scholarship, 0, Verdict.eligible, null, ['성적증명서', '재학증명서']),
    ('2', '교내 장학', NoticeCategory.scholarship, 5, Verdict.check, 'GPA', ['성적증명서']),
    ('3', '학부연구생', NoticeCategory.research, 12, Verdict.check, null, ['이력서']),
    ('4', '창업 캠프', NoticeCategory.startup, 3, Verdict.eligible, null, ['이력서']),
    ('5', '해커톤', NoticeCategory.startup, 20, Verdict.eligible, null, ['이력서']),
    ('6', '수강 정정', NoticeCategory.academic, null, Verdict.check, null, ['재학증명서']),
    ('7', '교환학생', NoticeCategory.academic, 6, Verdict.check, 'LANGUAGE', ['어학 성적', '성적증명서']),
  ];

  late final _notices = {
    for (final (id, name, category, days, _, _, _) in _rows)
      id: Notice(
        id: id,
        title: name,
        category: category,
        source: '',
        organization: '',
        postedAt: _now,
        applyStart: null,
        applyEnd: days == null ? null : _now.add(Duration(days: days)),
        applyEndTime: null,
        status: NoticeStatus.current,
        url: '',
      ),
  };

  late final _knowledge = Knowledge(
    seenAt: _now,
    groups: [
      for (final category in {for (final row in _rows) row.$3})
        KnowledgeGroup(
          category: category,
          chosen: true,
          notices: [
            for (final notice in _notices.values)
              if (notice.category == category)
                KnowledgeNotice(notice: notice, short: notice.title, saved: true, at: _now),
          ],
        ),
    ],
  );

  late final _details = {
    for (final (id, _, _, _, verdict, unknown, documents) in _rows)
      id: NoticeDetail(
        notice: _notices[id]!,
        analyzed: true,
        applyState: ApplyState.open,
        event: null,
        place: null,
        eligibility: [
          ProgramEligibility(
            program: null,
            verdict: verdict,
            conditions: [
              if (unknown != null) Condition(field: unknown, text: '', evidence: '', result: ConditionResult.unknown),
            ],
          ),
        ],
        submissions: documents,
        pastPosts: const [],
        verdict: verdict,
      ),
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.of(context, AppMotion.introBrain) == Duration.zero) return;
    _timer ??= Timer.periodic(AppMotion.introBrain, (_) => setState(() => _at = (_at + 1) % _brainViews.length));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (lens, shape) = _brainViews[_at];
    return Column(
      children: [
        AppLineTabs(options: [for (final it in Lens.values) (it, it.label)], selected: lens, onSelect: (_) {}),
        Expanded(
          child: ClipRect(
            child: KnowledgeGraph(
              shape: shape,
              board: KnowledgeBoard.sample(knowledge: _knowledge, lens: lens, details: _details, today: _now),
              selected: null,
              onPick: (_) {},
            ),
          ),
        ),
      ],
    );
  }
}

/// 마감 전날 알림이 온다.
class AlarmScene extends StatelessWidget {
  const AlarmScene({super.key});

  static const _bell = 'M12 4a6 6 0 0 0-6 6v4l-2 3h16l-2-3v-4a6 6 0 0 0-6-6zM12 4V2.5M10 20a2 2 0 0 0 4 0';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return _Loop(
      period: AppMotion.introAlarm,
      still: 2400,
      builder: (context, t) {
        final pick = _go(t, 800, 300) + _go(t, 1500, 300);
        final ring = _go(t, 1600, 300);
        final swing = t > 1600 && t < 3200 ? sin((t - 1600) / 130) * .28 * (1 - (t - 1600) / 1600) : 0.0;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(top: 0, left: 0, right: 0, child: _show(ring, const AlarmPreview(), from: const Offset(0, -50))),
            Positioned(
              top: 90,
              left: 0,
              right: 0,
              child: Center(
                child: Transform.rotate(
                  angle: swing,
                  alignment: Alignment.topCenter,
                  child: const LineIcon(_bell, size: 156),
                ),
              ),
            ),
            Positioned(
              top: 106,
              left: 218,
              child: Transform.scale(
                scale: ring,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: ShapeDecoration(color: colors.fgBrand, shape: const CircleBorder()),
                ),
              ),
            ),
            for (final (index, day) in ['22', '23', '24', '25'].indexed)
              Positioned(
                top: 278,
                left: 26 + index * 88,
                child: Container(
                  width: 56,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(color: colors.bgNeutralWeak, shape: const CircleBorder()),
                  child: Text(day, style: textTheme.bodyLarge),
                ),
              ),
            Positioned(
              top: 275,
              left: 23 + pick * 88,
              child: Container(
                width: 62,
                height: 62,
                decoration: ShapeDecoration(
                  shape: CircleBorder(side: BorderSide(color: colors.fgBrand, width: 3.5)),
                ),
              ),
            ),
            Positioned(
              top: 344,
              left: 290,
              width: 56,
              child: Text(
                '마감일',
                textAlign: TextAlign.center,
                style: textTheme.labelMedium?.copyWith(color: colors.fgBrand),
              ),
            ),
          ],
        );
      },
    );
  }
}
