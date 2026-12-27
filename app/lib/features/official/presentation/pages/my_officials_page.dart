import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../club/presentation/widgets/club_parts.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../me/presentation/widgets/detail_layout.dart' show currentOf;
import '../../domain/entities/official.dart';
import '../official_labels.dart';
import '../providers/official_data_providers.dart';
import '../widgets/official_logo.dart';

/// 내가 맡은 공식 계정.
class MyOfficialsPage extends ConsumerWidget {
  const MyOfficialsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => BackScaffold(
    title: '맡은 계정',
    body: CommunityGate(
      builder: (_) {
        final async = ref.watch(myOfficialsProvider), mine = currentOf(async);
        if (mine != null) return _list(context, ref, mine);
        return async.hasError && !async.isLoading
            ? MessageView.error(
                async.error!,
                title: '맡은 계정을 불러오지 못했어요',
                onRetry: () => ref.invalidate(myOfficialsProvider),
              )
            : const SkeletonList(row: SkeletonRow(leading: 48, isRound: true));
      },
    ),
  );

  Widget _list(BuildContext context, WidgetRef ref, List<OfficialAccount> mine) {
    if (mine.isEmpty) {
      return const MessageView(
        scene: SolidScene.gone,
        title: '맡은 계정이 아직 없어요',
        message: '단체의 대표가 운영자로 넣거나 동아리의 운영진이 되면 여기에 보여요.',
      );
    }
    return RefreshIndicator(
      onRefresh: () => ref.refresh(myOfficialsProvider.future).then<void>((_) {}, onError: (_) {}),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.s20),
        children: [
          Semantics(
            header: true,
            child: Text('${mine.length}개를 맡고 있어요', style: Theme.of(context).textTheme.headlineMedium),
          ),
          const ClubNote('글을 올릴 때 내 이름과 단체 이름 가운데 골라요.'),
          const SizedBox(height: AppSpace.s8),
          for (final account in mine)
            ClubTapRow(
              title: account.name,
              about: switch (account) {
                OfficialAccount(open: true) => account.role,
                OfficialAccount(deleted: true) => '${account.role} · 닫혔어요',
                _ => '${account.role} · 멈춰 있어요',
              },
              lead: OfficialLogo(name: account.name, url: account.logoUrl, size: 48),
              onTap: () => context.push(accountPath(account.id)),
            ),
          const SizedBox(height: AppSpace.s12),
          const ClubNote('역할이 바뀌어도 내 계정과 내 이름으로 올린 글은 그대로예요.'),
        ],
      ),
    );
  }
}
