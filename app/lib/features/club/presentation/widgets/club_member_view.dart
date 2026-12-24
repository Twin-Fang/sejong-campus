import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderBase;

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/community_labels.dart';
import '../../domain/entities/club.dart';
import '../providers/club_data_providers.dart';

/// 부원 명단과 채팅방 목록이 함께 쓰는 틀. 부원이 아니면 서버가 알려 준 까닭을 보인다.
class ClubMemberView<T> extends ConsumerWidget {
  const ClubMemberView({super.key, required this.title, required this.provider, required this.builder});

  final String title;
  final ProviderBase<AsyncValue<T>> provider;
  final List<Widget> Function(T data, MyClubs mine) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(provider), mine = ref.watch(myClubsProvider);
    final error = data.error ?? mine.error;
    return BackScaffold(
      title: title,
      body: switch ((data, mine)) {
        // 보는 동안 부원에서 빠졌으면 앞서 받은 것을 보이지 않는다
        (AsyncValue(value: final data?, hasError: false), AsyncValue(value: final mine?)) => ListView(
          padding: const EdgeInsets.all(AppSpace.s20),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: builder(data, mine),
        ),
        _ when error != null => MessageView.error(
          error,
          onRetry: () {
            ref.invalidate(provider);
            ref.invalidate(myClubsProvider);
          },
        ),
        _ => const SkeletonSections(),
      },
    );
  }
}

/// 요청을 하나씩 보낸다. 보내는 동안 [isBusy]라 버튼을 끈다.
mixin OneRequest<W extends StatefulWidget> on State<W> {
  bool isBusy = false;

  /// 되면 true, 안 되면 까닭을 알리고 false다.
  Future<bool> send(Future<void> Function() request) async {
    setState(() => isBusy = true);
    final done = await attempt(context, request);
    if (mounted) setState(() => isBusy = false);
    return done && mounted;
  }
}
