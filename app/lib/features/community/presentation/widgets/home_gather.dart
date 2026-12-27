import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../gather/presentation/gather_labels.dart';
import '../../../gather/presentation/providers/gather_data_providers.dart';
import '../../../gather/presentation/widgets/gather_rows.dart';
import 'home_part.dart';

/// 첫 화면에 보이는, 같이 할 사람을 찾는 글 몇 개.
class CommunityGather extends ConsumerWidget {
  const CommunityGather({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(homeGatheringsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomePartTitle(
          title: '같이 하기',
          description: async.value?.isEmpty ?? false ? '밥, 택시, 팀플을 같이할 사람을 모아 보세요' : '같이 할 사람을 찾고 있어요',
          onTap: () => context.push(gatherPath),
        ),
        HomePart(
          value: async,
          onRetry: () => ref.invalidate(homeGatheringsProvider),
          errorText: '글을 불러오지 못했어요',
          builder: (items) => Padding(padding: homeSide, child: GatherRows(items)),
        ),
      ],
    );
  }
}
