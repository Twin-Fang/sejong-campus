import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../community/presentation/widgets/content_menu.dart' show morePath;
import '../../../group_chat/presentation/widgets/course_chat_row.dart';
import '../../../home/presentation/widgets/home_section.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/course.dart';
import '../course_labels.dart';
import '../providers/course_data_providers.dart';
import '../widgets/post_rows.dart';

// 할 일은 다섯, 글은 셋을 먼저 보인다
const _todoPreview = 5;
const _postPreview = 3;

/// 과목 하나. 할 일, 공지, 자료를 한 화면에 모은다. 알림을 누르면 여는 화면이다.
class CoursePage extends ConsumerWidget {
  const CoursePage({super.key, required this.id});

  final int id;

  Future<void> _more(BuildContext context, Course course) async {
    final open = await showChoiceSheet<bool>(
      context,
      title: course.name,
      choices: const [(value: true, label: '집현캠퍼스에서 열기', detail: null), (value: false, label: '내 과목 설정', detail: null)],
    );
    if (open == null || !context.mounted) return;
    open ? await openLink(context, course.url) : await context.push('/courses/settings');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(courseDetailProvider(id));
    final detail = currentOf(async);
    final course = detail?.course;
    return BackScaffold(
      title: course?.name ?? '과목',
      subtitle: course == null ? null : courseAboutText(course),
      actions: [
        if (course != null)
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.s8),
            child: IconButton(
              tooltip: '과목 더 보기',
              onPressed: () => _more(context, course),
              icon: const LineIcon(morePath, size: 20),
            ),
          ),
      ],
      body: detail != null
          ? _Body(detail)
          : async.hasError && !async.isLoading
          ? CourseError(async.error!, onRetry: () => ref.invalidate(courseDetailProvider(id)))
          : const SkeletonSections(),
    );
  }
}

/// 과목이나 글을 받지 못했을 때. 연결을 끊었으면 연결하는 곳으로 보낸다.
class CourseError extends StatelessWidget {
  const CourseError(this.error, {super.key, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => switch (error) {
    AppException(reason: 'ECAMPUS_NOT_CONNECTED') => MessageView(
      message: errorMessageOf(error),
      actionLabel: '내 과목으로 가기',
      onAction: () => context.pushReplacement('/courses'),
    ),
    AppException(statusCode: 400 || 404) => MessageView(
      scene: SolidScene.lost,
      title: '찾지 못했어요',
      message: '집현캠퍼스에서 지웠거나 지금 듣지 않는 과목이에요.',
      actionLabel: '내 과목으로 가기',
      onAction: () => context.pushReplacement('/courses'),
    ),
    _ => MessageView.error(error, title: '과목을 불러오지 못했어요', onRetry: onRetry),
  };
}

class _Body extends StatefulWidget {
  const _Body(this.detail);

  final CourseDetail detail;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  bool _isOpen = false;

  @override
  Widget build(BuildContext context) {
    final (:course, :todos, :notices, :noticeCount, :materials, :materialCount) = widget.detail;
    final textTheme = Theme.of(context).textTheme;
    final shown = _isOpen ? todos : [...todos.take(_todoPreview)];
    Widget posts(CoursePostKind kind, String path, List<CoursePost> rows, int count) => HomeSection(
      title: kind.label,
      linkLabel: count > _postPreview ? '모두 보기' : null,
      onLink: () => context.push('/courses/${course.id}/$path'),
      child: rows.isEmpty ? SectionNote('새 ${kind.label}가 올라오면 여기에 보여요.') : PostRows([...rows.take(_postPreview)]),
    );
    return ListView(
      children: [
        if ((course.courseNumber, course.section) case (final number?, final section?))
          CourseChatRow(courseNumber: number, section: section),
        HomeSection(
          title: '할 일',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (todos.isEmpty) const SectionNote('과제나 영상이 올라오면 여기에 보여요.'),
              for (final (index, task) in shown.indexed) ...[if (index > 0) const Divider(), _TaskRow(task)],
              if (shown.length < todos.length) ...[
                const SizedBox(height: AppSpace.s8),
                AppButton(
                  label: '${todos.length - shown.length}개 더 보기',
                  neutral: true,
                  onPressed: () => setState(() => _isOpen = true),
                ),
              ],
            ],
          ),
        ),
        posts(CoursePostKind.notice, 'notices', notices, noticeCount),
        posts(CoursePostKind.material, 'materials', materials, materialCount),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s32),
          child: Text('제출과 영상 시청은 집현캠퍼스에서 해요.', style: textTheme.labelSmall?.copyWith(color: context.colors.fgMuted)),
        ),
      ],
    );
  }
}

/// 과제나 영상 한 줄. 누르면 기간을 보이고 집현캠퍼스에서 열게 한다.
class _TaskRow extends StatelessWidget {
  const _TaskRow(this.task);

  final CourseTask task;

  Future<void> _open(BuildContext context) => showAppBottomSheet<void>(
    context,
    builder: (sheet) {
      final textTheme = Theme.of(sheet).textTheme;
      return Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s8,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(keepWords(task.title), style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21)),
                    Text(keepWords(_aboutText), style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s16)),
                    Text(_stateText, style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s16)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s8),
            AppButton(
              label: '집현캠퍼스에서 열기',
              onPressed: () {
                Navigator.pop(sheet);
                openLink(context, task.url);
              },
            ),
            AppButton(label: '닫기', neutral: true, onPressed: () => Navigator.pop(sheet)),
          ],
        ),
      );
    },
  );

  bool get _isDone => task.done == true;

  String get _aboutText => switch (task.endsAt) {
    null => '${task.kind.label} · 마감이 따로 없어요',
    final at when isToday(at) => '${task.kind.label} · 오늘 ${clockText(at)}까지',
    final at => '${task.kind.label} · ${dueTimeText(at)}까지',
  };

  /// 냈는지, 얼마나 남았는지.
  String get _stateText {
    if (_isDone) return task.kind.doneLabel;
    final at = task.endsAt;
    if (at == null) return '';
    if (!task.isOpen) return '마감됐어요';
    return daysLeft(seoulTime(at)) == 0 ? '오늘까지예요' : dueLeftText(at);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isOver = !task.isOpen;
    final faded = isOver ? colors.fgSubtle : null;
    final at = task.endsAt;
    final state = Text(
      _stateText,
      style: textTheme.bodyMedium?.copyWith(
        fontWeight: AppFont.bold,
        color: faded ?? (at != null && isDueSoon(at) ? colors.fgBrand : colors.fgNeutral),
      ),
    );
    final large = usesLargeText(context);
    return MergeSemantics(
      child: InkWell(
        onTap: () => _open(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              spacing: AppSpace.s12,
              children: [
                LineIcon(task.kind.iconPath, color: faded),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(keepWords(task.title), style: textTheme.bodyLarge?.copyWith(color: faded)),
                      Text(keepWords(_aboutText), style: textTheme.bodyMedium),
                      if (large) state,
                    ],
                  ),
                ),
                if (!large) state,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
