import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/club.dart';
import '../providers/club_data_providers.dart';

/// 내가 운영하는 동아리를 받아 그리는 화면. 운영진이 아니면 서버가 알려 준 까닭을 보인다.
class ManagedClubView extends ConsumerWidget {
  const ManagedClubView({
    super.key,
    required this.id,
    required this.title,
    required this.builder,
    this.waiting = const SkeletonForm(),
  });

  final String id;
  final String title;
  final Widget Function(Club club) builder;
  final Widget waiting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return BackScaffold(
      title: title,
      body: switch (ref.watch(managedClubProvider(id))) {
        AsyncValue(value: final club?) => builder(club),
        AsyncValue(isLoading: true) => waiting,
        AsyncValue(:final error?) => MessageView.error(error, onRetry: () => ref.invalidate(managedClubProvider(id))),
        _ => const SizedBox.shrink(),
      },
    );
  }
}
