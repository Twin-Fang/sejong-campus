import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/club.dart';
import '../providers/club_data_providers.dart';

/// 동아리 목록을 받아 그리는 화면. 홈과 찾기가 함께 쓴다.
class ClubsView extends ConsumerWidget {
  const ClubsView({super.key, this.skeletonHeader = const [], required this.children});

  final List<Widget> skeletonHeader;
  final List<Widget> Function(List<ClubSummary> clubs) children;

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (ref.watch(clubListProvider)) {
    AsyncValue(value: final clubs?) => RefreshIndicator(
      // 실패하면 보던 목록을 그대로 둔다
      onRefresh: () => ref.refresh(clubListProvider.future).then((_) {}, onError: (_) {}),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(AppSpace.s20).add(EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom)),
        children: children(clubs),
      ),
    ),
    AsyncValue(isLoading: true) => SkeletonList(
      header: skeletonHeader,
      row: const SkeletonRow(leading: 48, isRound: true, lines: [.4, .7]),
    ),
    // 떠 있는 하단 메뉴가 버튼을 가리지 않게 비운다
    AsyncValue(:final error?) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: MessageView.error(error, title: '동아리를 불러오지 못했어요', onRetry: () => ref.invalidate(clubListProvider)),
    ),
    _ => const SizedBox.shrink(),
  };
}
