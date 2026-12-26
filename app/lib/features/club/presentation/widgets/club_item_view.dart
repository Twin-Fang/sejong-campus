import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import 'managed_club_view.dart';

/// 운영진이 새로 만들거나 고치는 화면을 연다. [provider]가 있으면 고칠 것을 먼저 받는다.
class ClubItemView<T extends Object> extends ConsumerWidget {
  const ClubItemView({
    super.key,
    required this.clubId,
    required this.title,
    required this.what,
    required this.provider,
    required this.builder,
  });

  final String clubId;
  final String title;

  /// 불러오지 못했을 때의 이름. "공지를"처럼 적는다.
  final String what;
  final FutureProvider<T>? provider;
  final Widget Function(T? old) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ManagedClubView(
    id: clubId,
    title: title,
    builder: (_) {
      final provider = this.provider;
      if (provider == null) return builder(null);
      final async = ref.watch(provider);
      if (async.value case final old?) return builder(old);
      return BackScaffold(
        title: title,
        body: async.hasError && !async.isLoading
            ? MessageView.error(async.error!, title: '$what 불러오지 못했어요', onRetry: () => ref.invalidate(provider))
            : const SkeletonForm(),
      );
    },
  );
}
