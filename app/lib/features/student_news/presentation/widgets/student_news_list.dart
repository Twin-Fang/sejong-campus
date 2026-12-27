import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../../core/widgets/write_scaffold.dart';
import '../../../../router/locations.dart';
import '../../domain/entities/student_news.dart';
import '../providers/student_news_data_providers.dart';
import 'news_cell.dart';

/// 공지 화면의 학생 소식. 올린 학생의 이름이 보여서 로그인한 학생만 본다.
class StudentNewsList extends ConsumerStatefulWidget {
  const StudentNewsList({super.key});

  @override
  ConsumerState<StudentNewsList> createState() => _StudentNewsListState();
}

class _StudentNewsListState extends ConsumerState<StudentNewsList> {
  StudentNewsKind? _kind;

  Future<void> _refresh() async {
    ref.invalidate(studentNewsListProvider);
    // 실패는 화면이 알린다
    await ref.read(studentNewsListProvider.future).then<void>((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(sessionTokenProvider) == null) {
      return MessageView(
        scene: SolidScene.saved,
        title: '로그인하면 학생 소식을 볼 수 있어요',
        message: '학생과 동아리, 학생회가 여는 공연, 전시, 대회를 알려 드려요.',
        actionLabel: '로그인하기',
        onAction: () => context.push(loginLocation()),
      );
    }
    final news = ref.watch(studentNewsListProvider);
    return WriteScaffold(
      label: '소식 올리기',
      onWrite: () => context.push('/student-news/new'),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
            child: Row(
              spacing: AppSpace.s8,
              children: [
                for (final kind in [null, ...StudentNewsKind.values])
                  AppChip(
                    label: kind?.label ?? '모두',
                    selected: kind == _kind,
                    onTap: () => setState(() => _kind = kind),
                  ),
              ],
            ),
          ),
          Expanded(
            child: switch (news) {
              AsyncValue(value: final list?, isReloading: false) => AppRefreshView(
                onRefresh: _refresh,
                slivers: [_content(list.where((it) => _kind == null || it.content.kind == _kind).toList())],
              ),
              AsyncValue(isLoading: true) => const SkeletonList(),
              AsyncValue(:final error?) => MessageView.error(
                error,
                title: '학생 소식을 불러오지 못했어요',
                onRetry: () => ref.invalidate(studentNewsListProvider),
              ),
              _ => const SizedBox.shrink(),
            },
          ),
        ],
      ),
    );
  }

  Widget _content(List<StudentNews> list) {
    if (list.isEmpty) {
      return SliverFillRemaining(
        child: MessageView(
          scene: SolidScene.gone,
          title: _kind == null ? '학생 소식을 올려 보세요' : '새 소식이 올라오면 여기에 보여요',
          message: _kind == null ? '공연, 전시, 대회를 학교 학생에게 알릴 수 있어요.' : '다른 종류를 골라 볼 수도 있어요.',
        ),
      );
    }
    final now = list.where((it) => it.content.hasStarted).toList();
    final soon = list.where((it) => !it.content.hasStarted).toList();
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, writeButtonSpace),
      sliver: SliverList.list(
        children: [
          for (final (title, group) in [('지금 하고 있어요', now), ('곧 해요', soon)])
            if (group.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s12, bottom: AppSpace.s12),
                child: Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
              ),
              NewsGrid(group),
              const SizedBox(height: AppSpace.s12),
            ],
        ],
      ),
    );
  }
}
