import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/image_viewer.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../feed/presentation/providers/feed_data_providers.dart' show feedPhotoProvider;
import '../../../notice/presentation/notice_labels.dart';
import '../../../saves/presentation/widgets/save_button.dart' show BookmarkButton;
import '../../../todo/presentation/providers/todo_data_providers.dart';
import '../../../todo/todo_providers.dart';
import '../../domain/entities/student_news.dart';
import '../../student_news_providers.dart';
import '../providers/student_news_data_providers.dart';
import '../student_news_labels.dart';
import '../widgets/news_body.dart';
import '../widgets/news_poster.dart';

const _morePath = 'M6 12v.1M12 12v.1M18 12v.1';

/// 소식 하나.
class StudentNewsPage extends ConsumerWidget {
  const StudentNewsPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(studentNewsProvider(id)), error = async.error;
    if (async.value case final news? when !async.isReloading) return _Detail(key: ValueKey(news.id), news: news);
    return BackScaffold(
      title: '학생 소식',
      body: error == null || async.isLoading
          ? const SkeletonDetail(top: Skeleton(height: 320, radius: AppRadius.r3))
          : error is AppException && const {400, 404}.contains(error.statusCode)
          ? const MessageView(scene: SolidScene.lost, title: '소식을 찾지 못했어요', message: '끝났거나 내려간 소식일 수 있어요.')
          : MessageView.error(error, title: '소식을 불러오지 못했어요', onRetry: () => ref.invalidate(studentNewsProvider(id))),
    );
  }
}

class _Detail extends ConsumerStatefulWidget {
  const _Detail({super.key, required this.news});

  final StudentNews news;

  @override
  ConsumerState<_Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<_Detail> {
  late bool _saved = widget.news.saved;
  late bool _reported = widget.news.reported;
  bool _added = false;
  bool _busy = false;

  Future<void> _save() async {
    final saved = !_saved;
    AppHaptics.light();
    setState(() => _saved = saved);
    if (!await attempt(context, () => ref.read(studentNewsRepositoryProvider).setSaved(widget.news.id, saved: saved))) {
      if (mounted) setState(() => _saved = !saved);
      return;
    }
    if (!mounted) return;
    ref.invalidate(savedStudentNewsProvider);
    showNotice(context, saved ? '저장했어요' : '저장을 풀었어요', kind: saved ? NoticeKind.done : NoticeKind.undone);
  }

  /// 하기 전이면 시작하는 날에, 하고 있으면 끝나는 날에 첫 분류로 넣는다.
  Future<void> _addTodo() async {
    final content = widget.news.content, repository = ref.read(todoRepositoryProvider);
    final day = seoulTime(content.hasStarted ? content.endsAt : content.startsAt).toIso8601String().substring(0, 10);
    setState(() => _busy = true);
    final done = await attempt(context, () async {
      final category = (await repository.getDay(day)).groups.first.category;
      await repository.create((content: content.title, categoryId: category.id, date: day, repeatDays: const <int>{}));
    });
    if (!mounted) return;
    setState(() {
      _busy = false;
      _added = done;
    });
    if (!done) return;
    ref.invalidate(todoDayProvider);
    showNotice(context, '할 일에 넣었어요');
  }

  Future<void> _more() async {
    final news = widget.news;
    if (_reported) return showNotice(context, '신고한 소식이에요', kind: NoticeKind.info);
    final picked = await showChoiceSheet(
      context,
      title: '무엇을 할까요?',
      choices: [(value: true, label: news.mine ? '고치거나 내리기' : '신고하기', detail: null)],
    );
    if (picked == null || !mounted) return;
    if (news.mine) {
      context.push('/student-news/mine/${news.id}');
      return;
    }
    final reason = await showChoiceSheet(
      context,
      title: '이 소식에 어떤 문제가 있어요?',
      choices: [
        for (final reason in StudentNewsReportReason.values) (value: reason, label: reason.label, detail: null),
      ],
    );
    if (reason == null || !mounted) return;
    if (!await attempt(context, () => ref.read(studentNewsRepositoryProvider).report(news.id, reason)) || !mounted) {
      return;
    }
    setState(() => _reported = true);
    showNotice(context, '신고했어요. 확인할게요.');
  }

  @override
  Widget build(BuildContext context) {
    final news = widget.news, content = news.content, linkUrl = content.linkUrl;
    return BackScaffold(
      title: '학생 소식',
      actions: [IconButton(tooltip: '더 보기', onPressed: _more, icon: const LineIcon(_morePath))],
      body: Column(
        children: [
          Expanded(
            child: ListView(
              children: [
                _Posters(news: news),
                Padding(
                  padding: const EdgeInsets.all(AppSpace.s20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      NewsBody(
                        content: content,
                        host: news.host,
                        trailing: BookmarkButton(saved: _saved, onPressed: _save),
                      ),
                      if (linkUrl != null) ...[
                        const SizedBox(height: AppSpace.s16),
                        AppButton(
                          label: '링크 열기',
                          neutral: true,
                          compact: true,
                          onPressed: () => openLink(context, linkUrl),
                        ),
                      ],
                      if (news.host.member != null || hostAccountId(news.host) != null) ...[
                        const SizedBox(height: AppSpace.s24),
                        Text(
                          keepWords(
                            '${hostRole(news.host)}${news.host.member != null ? '이' : '가'} 올린 소식이에요. 학교 공지와는 달라요.',
                          ),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
            child: AppButton(
              label: content.hasEnded
                  ? '끝난 소식이에요'
                  : _added
                  ? '할 일에 넣었어요'
                  : '할 일에 넣기',
              onPressed: _busy || _added || content.hasEnded ? null : _addTodo,
            ),
          ),
        ],
      ),
    );
  }
}

/// 옆으로 넘기는 포스터. 누르면 크게 본다.
class _Posters extends ConsumerStatefulWidget {
  const _Posters({required this.news});

  final StudentNews news;

  @override
  ConsumerState<_Posters> createState() => _PostersState();
}

class _PostersState extends ConsumerState<_Posters> {
  static const _side = 45.0;

  int _at = 0;

  void _open(String path) {
    final bytes = ref.read(feedPhotoProvider(path)).value;
    if (bytes == null) return;
    showImageViewer(context, (name: '포스터.jpg', contentType: 'image/jpeg', bytes: bytes));
  }

  @override
  Widget build(BuildContext context) {
    final StudentNews(:id, content: StudentNewsContent(:posterIds, :title)) = widget.news;
    return ColoredBox(
      color: context.colors.bgNeutralWeak,
      child: LayoutBuilder(
        builder: (context, box) => SizedBox(
          height: (box.maxWidth - _side * 2) / posterRatio + AppSpace.s16 * 2,
          child: Stack(
            children: [
              PageView(
                onPageChanged: (at) => setState(() => _at = at),
                children: [
                  for (final (index, posterId) in posterIds.indexed)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: _side, vertical: AppSpace.s16),
                      child: Semantics(
                        button: true,
                        hint: '크게 보기',
                        child: GestureDetector(
                          onTap: () => _open(posterPath(id, posterId)),
                          child: NewsPoster(posterPath(id, posterId), label: '$title 포스터 ${index + 1}'),
                        ),
                      ),
                    ),
                ],
              ),
              if (posterIds.length > 1)
                Positioned(
                  right: AppSpace.s12,
                  bottom: AppSpace.s12,
                  child: DecoratedBox(
                    decoration: const ShapeDecoration(color: Color(0x99000000), shape: StadiumBorder()),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s4),
                      child: Text(
                        '${_at + 1}/${posterIds.length}',
                        semanticsLabel: '포스터 ${posterIds.length}장 가운데 ${_at + 1}번째',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.onSolid),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
