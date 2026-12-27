import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../classroom/classroom_providers.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../me/domain/entities/timetable.dart';
import '../../../me/presentation/providers/me_data_providers.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../course_providers.dart';
import '../../domain/entities/course.dart';
import '../course_labels.dart';
import '../providers/course_data_providers.dart';
import '../widgets/course_sections.dart';
import '../widgets/due_rows.dart';

const _bookPath =
    'M12 6.500C10 5 7 5 4 5.500V18c3-.5 6-.5 8 1 2-1.500 5-1.500 8-1V5.500C17 5 14 5 12 6.500ZM12 6.500V19';
const _calendarPath = 'M5 6.500h14V19H5ZM5 10.500h14M8.500 4.500v3M15.500 4.500v3';
const _clockPath = 'M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16M12 8v4.500l2.500 1.500';
const _slidersPath = 'M4 8h9M17 8h3M4 16h3M11 16h9M15 6a2 2 0 1 0 0 4a2 2 0 1 0 0-4M9 14a2 2 0 1 0 0 4a2 2 0 1 0 0-4';

// 가장 급한 것 하나와 그다음 셋을 먼저 보인다
const _previewCount = 4;

/// 화면 가운데에 놓는 안내.
Widget _empty({
  required String title,
  required String message,
  String icon = _bookPath,
  String? label,
  VoidCallback? onTap,
}) => Center(
  child: EmptyView(icon: icon, title: title, message: message, actionLabel: label, onAction: onTap),
);

const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

/// 내 과목. 급한 마감이 먼저 나오고 과목은 그 아래에 있다. 집현캠퍼스를 연결하지 않았으면 연결을 안내한다.
class CoursesPage extends ConsumerWidget {
  const CoursesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(courseConnectionProvider);
    final connection = currentOf(async);
    return BackScaffold(
      title: '내 과목',
      actions: [
        if (connection?.connected ?? false)
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.s8),
            child: IconButton(
              tooltip: '내 과목 설정',
              onPressed: () => context.push('/courses/settings'),
              icon: const LineIcon(_slidersPath),
            ),
          ),
      ],
      body: connection == null
          ? _pending(async, ref)
          : connection.connected
          ? _Connected(connection)
          : _empty(
              title: '과목 공지와 마감을 여기에서 봐요',
              message: '집현캠퍼스를 연결하면 과제와 영상 마감이 가까운 것부터 보이고, 새 공지도 알려 드려요.',
              label: '집현캠퍼스 연결하기',
              onTap: () => context.push('/courses/connect'),
            ),
    );
  }
}

Widget _pending(AsyncValue<Object?> async, WidgetRef ref) => async.hasError && !async.isLoading
    ? MessageView.error(async.error!, title: '내 과목을 불러오지 못했어요', onRetry: () => refreshCourses(ref))
    : const SkeletonList();

class _Connected extends ConsumerStatefulWidget {
  const _Connected(this.connection);

  final CourseConnection connection;

  @override
  ConsumerState<_Connected> createState() => _ConnectedState();
}

class _ConnectedState extends ConsumerState<_Connected> {
  bool _isOpen = false;

  /// 집현캠퍼스에서 다시 가져온다. 방금 가져왔으면 서버가 언제 다시 할 수 있는지 알려 준다.
  Future<void> _refresh() async {
    try {
      await ref.read(courseRepositoryProvider).refresh();
    } catch (error) {
      if (mounted) showNotice(context, errorMessageOf(error), kind: NoticeKind.info);
    }
    if (mounted) refreshCourses(ref);
  }

  @override
  Widget build(BuildContext context) {
    final connection = widget.connection;
    final coursesAsync = ref.watch(myCoursesProvider), deadlinesAsync = ref.watch(courseDeadlinesProvider);
    final mine = currentOf(coursesAsync), deadlines = currentOf(deadlinesAsync);
    if (mine == null || deadlines == null) return _pending(mine == null ? coursesAsync : deadlinesAsync, ref);
    final checkedAt = connection.checkedAt;
    if (checkedAt == null && !connection.passwordRequired) {
      return connection.collecting
          ? _empty(title: '과목을 가져오고 있어요', message: '처음에는 1분쯤 걸려요. 다른 화면에 다녀와도 돼요.')
          : _empty(title: '과목을 다 가져오지 못했어요', message: '집현캠퍼스가 잠시 답하지 않았을 수 있어요.', label: '다시 가져오기', onTap: _refresh);
    }
    if (mine.courses.isEmpty && !connection.passwordRequired) return _noCourses(mine);
    final dues = groupDues(deadlines);
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSpace.s32),
        children: [
          if (connection.passwordRequired) ...[
            const _Reconnect(),
            const SectionGap(),
            if (checkedAt != null && dues.isNotEmpty) ...[
              _heading(context, '${monthDay(seoulTime(checkedAt))}까지 받은 마감'),
              Padding(padding: _side, child: DueRows(dues)),
            ],
          ] else if (dues.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpace.s20),
              child: Text('지금 낼 과제와 볼 영상을 모두 마쳤어요.', style: Theme.of(context).textTheme.bodyMedium),
            )
          else ...[
            _FirstDue(dues.first),
            Padding(
              padding: _side,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DueRows([...(_isOpen ? dues : dues.take(_previewCount)).skip(1)]),
                  if (!_isOpen && dues.length > _previewCount) ...[
                    const SizedBox(height: AppSpace.s8),
                    AppButton(
                      label: '${dues.length - _previewCount}개 더 보기',
                      neutral: true,
                      onPressed: () => setState(() => _isOpen = true),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (!connection.passwordRequired) ...[
            const SizedBox(height: AppSpace.s20),
            const SectionGap(),
            for (final (title, rows) in [
              ('과목', mine.courses.indexed.where((it) => !it.$2.extracurricular)),
              ('비교과', mine.courses.indexed.where((it) => it.$2.extracurricular)),
            ])
              if (rows.isNotEmpty) ...[
                _heading(context, title),
                for (final (index, course) in rows)
                  _CourseRow(course, tone: index, about: courseIdentityText(course, mine.hiddenInfo)),
              ],
          ],
          if (checkedAt != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s28, AppSpace.s20, 0),
              child: Text(
                '${mine.year}년 ${mine.term} · ${checkedText(checkedAt)}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: context.colors.fgMuted),
              ),
            ),
        ],
      ),
    );
  }

  Widget _noCourses(MyCourses mine) {
    final isVacation = onVacation(ref.watch(calendarProvider).value ?? const [], seoulNow());
    final next = mine.term.startsWith('1') ? '2학기' : '1학기';
    return _empty(
      icon: _calendarPath,
      title: isVacation ? '${mine.term} 수업이 끝났어요' : '이번 학기 과목을 기다리고 있어요',
      message: '${isVacation ? next : mine.term} 과목이 집현캠퍼스에 올라오면 여기에 바로 보여 드려요.',
      label: isVacation ? '다음 학기 시간표 짜기' : null,
      onTap: () => context.push('/timetable'),
    );
  }
}

Widget _heading(BuildContext context, String title) => Padding(
  padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s28, AppSpace.s20, AppSpace.s4),
  child: Semantics(
    header: true,
    child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: AppFont.s21)),
  ),
);

/// 가장 급한 마감 하나를 크게 보인다.
class _FirstDue extends StatelessWidget {
  const _FirstDue(this.due);

  final CourseDue due;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Material(
        color: colors.bgBrandWeak,
        child: InkWell(
          onTap: () => context.push('/courses/${due.task.courseId}'),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  spacing: AppSpace.s6,
                  children: [
                    LineIcon(_clockPath, size: 20, color: colors.fgBrand),
                    Expanded(
                      child: Text(
                        dueLeftText(due.endsAt),
                        style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold, color: colors.fgBrand),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s4),
                Text(keepWords(dueTitle(due)), style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21)),
                Text(keepWords(dueAboutText(due)), style: textTheme.bodyMedium),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CourseRow extends StatelessWidget {
  const _CourseRow(this.course, {required this.tone, required this.about});

  final Course course;
  final int tone;

  /// 학수번호, 분반, 교수님 이름. 보일 것이 없으면 빈 글이다.
  final String about;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final news = courseNewsText(course);
    return MergeSemantics(
      child: InkWell(
        onTap: () => context.push('/courses/${course.id}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
          child: IntrinsicHeight(
            child: Row(
              spacing: AppSpace.s12,
              children: [
                Container(
                  width: AppSpace.s4,
                  decoration: BoxDecoration(
                    color: colors.lessonInks[tone % colors.lessonInks.length],
                    borderRadius: BorderRadius.circular(AppRadius.r1),
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      NewTitle(course.name, isNew: course.hasNew),
                      if (about.isNotEmpty) Text(keepWords(about), style: textTheme.bodyMedium),
                      if (news.isNotEmpty)
                        Text(
                          news,
                          style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold, color: colors.fgNeutral),
                        ),
                    ],
                  ),
                ),
                LineIcon(nextPath, size: 20, color: colors.fgSubtle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 이름 뒤에 새 글의 점을 붙인다.
class NewTitle extends StatelessWidget {
  const NewTitle(this.title, {super.key, required this.isNew});

  final String title;
  final bool isNew;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: keepWords(title),
      children: [
        if (isNew)
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Semantics(
              label: '새 글',
              child: Container(
                width: AppSpace.s8,
                height: AppSpace.s8,
                margin: const EdgeInsets.only(left: AppSpace.s6),
                decoration: BoxDecoration(color: context.colors.fgBrand, shape: BoxShape.circle),
              ),
            ),
          ),
      ],
    ),
    style: Theme.of(context).textTheme.bodyLarge,
  );
}

/// 학교가 저장한 비밀번호를 거절했을 때 다시 받는다.
class _Reconnect extends ConsumerStatefulWidget {
  const _Reconnect();

  @override
  ConsumerState<_Reconnect> createState() => _ReconnectState();
}

class _ReconnectState extends ConsumerState<_Reconnect> {
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    if (_password.text.isEmpty) return showErrorNotice(context, '포털 비밀번호를 입력해 주세요.');
    setState(() => _busy = true);
    final done = await attempt(context, () async {
      await ref.read(classroomRepositoryProvider).connectSchool(_password.text);
      await ref.read(courseRepositoryProvider).connect();
    });
    if (!mounted) return;
    setState(() => _busy = false);
    done ? refreshCourses(ref) : _password.clear();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s8,
        children: [
          Text(keepWords('학교 비밀번호를 다시 알려 주세요'), style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21)),
          Text(keepWords('학교가 전에 쓰던 비밀번호를 받지 않았어요. 새 비밀번호를 넣으면 과목 소식을 다시 받을 수 있어요.'), style: textTheme.bodyMedium),
          const SizedBox(height: AppSpace.s4),
          AppTextField(
            label: '포털 비밀번호',
            controller: _password,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            obscureText: true,
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpace.s4),
          AppButton(label: _busy ? '연결하고 있어요' : '다시 연결하기', onPressed: _busy ? null : _submit),
        ],
      ),
    );
  }
}
