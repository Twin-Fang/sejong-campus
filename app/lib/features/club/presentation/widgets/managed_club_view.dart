import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/club.dart';
import '../providers/club_data_providers.dart';

/// 내가 운영하는 동아리를 받아 쓰는 화면을 연다. 머리줄은 [builder]의 화면이 그린다.
/// 운영진이 아니면 서버가 알려 준 까닭을 보인다.
class ManagedClubView extends ConsumerWidget {
  const ManagedClubView({super.key, required this.id, required this.title, required this.builder});

  final String id;
  final String title;
  final Widget Function(Club club) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(managedClubProvider(id));
    if (async.value case final club?) return builder(club);
    return BackScaffold(
      title: title,
      body: async.hasError && !async.isLoading
          ? MessageView.error(
              async.error!,
              title: '동아리를 불러오지 못했어요',
              onRetry: () => ref.invalidate(managedClubProvider(id)),
            )
          : const SkeletonForm(),
    );
  }
}
