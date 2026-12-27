import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../../core/widgets/write_scaffold.dart';
import '../../../club/presentation/widgets/club_form.dart' show leaveTo;
import '../../../club/presentation/widgets/club_member_view.dart' show OneRequest;
import '../../domain/entities/student_news.dart';
import '../../student_news_providers.dart';
import '../providers/student_news_data_providers.dart';
import '../student_news_labels.dart';
import '../widgets/news_body.dart';
import '../widgets/news_poster.dart';

const _home = '/student-news/mine';

Color _colorOf(BuildContext context, NewsTone tone) => switch (tone) {
  NewsTone.good => context.colors.fgPositive,
  NewsTone.hot => context.colors.fgBrand,
  NewsTone.plain => context.colors.fgNeutral,
};

/// 내 이름으로 올린 소식과 내가 운영하는 동아리, 맡은 단체의 소식.
class MyStudentNewsListPage extends ConsumerWidget {
  const MyStudentNewsListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => BackScaffold(
    title: '내가 올린 소식',
    body: WriteScaffold(
      label: '소식 올리기',
      onWrite: () => context.push('/student-news/new'),
      body: switch (ref.watch(myStudentNewsListProvider)) {
        AsyncValue(value: final list?, isReloading: false) when list.isEmpty => const MessageView(
          scene: SolidScene.gone,
          title: '학생 소식을 올려 보세요',
          message: '공연, 전시, 대회를 학교 학생에게 알릴 수 있어요.',
        ),
        AsyncValue(value: final list?, isReloading: false) => AppRefreshView(
          onRefresh: () => ref.refresh(myStudentNewsListProvider.future).then<void>((_) {}, onError: (_) {}),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.only(bottom: writeButtonSpace),
              sliver: SliverList.separated(
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
                itemBuilder: (_, index) => _MyRow(list[index]),
              ),
            ),
          ],
        ),
        AsyncValue(isLoading: true) => const SkeletonList(),
        AsyncValue(:final error?) => MessageView.error(
          error,
          title: '내가 올린 소식을 불러오지 못했어요',
          onRetry: () => ref.invalidate(myStudentNewsListProvider),
        ),
        _ => const SizedBox.shrink(),
      },
    ),
  );
}

class _MyRow extends StatelessWidget {
  const _MyRow(this.item);

  final MyStudentNews item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme, news = item.news, state = stateOf(item);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.push('$_home/${news.id}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s14,
              children: [
                SizedBox(
                  width: 68,
                  child: NewsPoster(posterPath(news.id, news.content.posterIds.first), radius: AppRadius.r2),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.label,
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: AppFont.bold,
                          color: _colorOf(context, state.tone),
                        ),
                      ),
                      Text(
                        keepWords(news.content.title),
                        style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold),
                      ),
                      Text(keepWords(mineHostText(item)), style: textTheme.bodyMedium),
                      Text(keepWords(mineAbout(item)), style: textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 올린 소식 하나의 상태와 할 수 있는 일.
class MyStudentNewsPage extends ConsumerWidget {
  const MyStudentNewsPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(myStudentNewsProvider(id)), error = async.error;
    return BackScaffold(
      title: '내가 올린 소식',
      body: async.value != null && !async.isReloading
          ? _MyDetail(async.value!)
          : error == null || async.isLoading
          ? const SkeletonSections()
          : error is AppException && const {400, 403, 404}.contains(error.statusCode)
          ? const MessageView(scene: SolidScene.lost, title: '소식을 찾지 못했어요', message: '이미 지웠을 수 있어요.')
          : MessageView.error(error, title: '소식을 불러오지 못했어요', onRetry: () => ref.invalidate(myStudentNewsProvider(id))),
    );
  }
}

class _MyDetail extends ConsumerStatefulWidget {
  const _MyDetail(this.item);

  final MyStudentNews item;

  @override
  ConsumerState<_MyDetail> createState() => _MyDetailState();
}

class _MyDetailState extends ConsumerState<_MyDetail> with OneRequest {
  String get _id => widget.item.news.id;

  Future<void> _takeDown() async {
    if (!await showConfirmDialog(
          context,
          title: '소식을 내릴까요?',
          message: '다른 학생에게 보이지 않아요. 다시 올리려면 새로 신청해 주세요.',
          confirmLabel: '내리기',
        ) ||
        !mounted) {
      return;
    }
    await _finish(() => ref.read(studentNewsRepositoryProvider).takeDown(_id), '소식을 내렸어요');
  }

  /// 확인받기 전의 신청은 거두는 것이다.
  Future<void> _delete() async {
    final isPending = widget.item.status == StudentNewsStatus.pending;
    if (!await showConfirmDialog(
          context,
          title: isPending ? '신청을 거둘까요?' : '이 소식을 지울까요?',
          message: isPending ? '적은 내용도 함께 지워요.' : '포스터와 내용을 지우고 이 목록에서도 빠져요.',
          confirmLabel: isPending ? '거두기' : '지우기',
        ) ||
        !mounted) {
      return;
    }
    await _finish(
      () => ref.read(studentNewsRepositoryProvider).delete(_id),
      isPending ? '신청을 거뒀어요' : '소식을 지웠어요',
      leaves: true,
    );
  }

  Future<void> _finish(Future<void> Function() action, String done, {bool leaves = false}) async {
    final container = ProviderScope.containerOf(context);
    if (!await send(action) || !mounted) return;
    showNotice(context, done);
    if (leaves) leaveTo(context, _home);
    refreshStudentNews(container);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item, news = item.news, content = item.latest, state = stateOf(item);
    final textTheme = Theme.of(context).textTheme, colors = context.colors;
    void edit() => context.push('$_home/$_id/edit');
    final (String, VoidCallback)? main = item.isLive
        ? ('소식 보기', () => context.push('/student-news/$_id'))
        : switch (item.status) {
            StudentNewsStatus.rejected || StudentNewsStatus.hidden => ('고쳐서 다시 신청하기', edit),
            _ => null,
          };
    final others = [
      if (item.isLive || item.status == StudentNewsStatus.pending) ('고치기', edit),
      if (item.status == StudentNewsStatus.approved && !item.isLive)
        ('같은 내용으로 새로 올리기', () => context.push('/student-news/new?from=$_id')),
      if (item.isLive) ('내리기', _takeDown) else (item.status == StudentNewsStatus.pending ? '신청 거두기' : '지우기', _delete),
    ];
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s20),
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpace.s16),
          decoration: BoxDecoration(
            color: switch (state.tone) {
              NewsTone.good => colors.bgPositiveWeak,
              NewsTone.hot => colors.bgBrandWeak,
              NewsTone.plain => colors.bgNeutralWeak,
            },
            borderRadius: BorderRadius.circular(AppRadius.r4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s4,
            children: [
              Text(
                state.label,
                style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21, color: _colorOf(context, state.tone)),
              ),
              Text(keepWords(state.about), style: textTheme.bodyMedium),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s14),
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            if (main case (final label, final onPressed)) AppButton(label: label, compact: true, onPressed: onPressed),
            for (final (label, onPressed) in others)
              AppButton(label: label, neutral: true, compact: true, onPressed: isBusy ? null : onPressed),
          ],
        ),
        const SizedBox(height: AppSpace.s20),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: AppSpace.s10,
            children: [
              for (final (index, posterId) in content.posterIds.indexed)
                SizedBox(
                  width: content.posterIds.length > 1 ? 108 : 150,
                  child: NewsPoster(posterPath(_id, posterId), label: '${content.title} 포스터 ${index + 1}'),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s20),
        NewsBody(content: content, host: news.host, uploader: item.uploader),
        if (content.linkUrl case final linkUrl?)
          Align(
            alignment: Alignment.centerLeft,
            child: AppLinkButton(label: linkUrl, onPressed: () => openLink(context, linkUrl)),
          ),
      ],
    );
  }
}
