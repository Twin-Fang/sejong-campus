import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderBase;

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../community/presentation/community_labels.dart';
import '../../domain/entities/club.dart';
import '../providers/club_data_providers.dart';

/// 부원과 운영진이 보는 화면이 함께 쓰는 틀. 볼 수 없으면 서버가 알려 준 까닭을 보인다.
class ClubMemberView<T> extends ConsumerWidget {
  const ClubMemberView({
    super.key,
    required this.title,
    required this.what,
    required this.provider,
    required this.builder,
    this.bottom,
  });

  final String title;

  /// 불러오지 못했을 때의 이름. "공지를"처럼 적는다.
  final String what;
  final ProviderBase<AsyncValue<T>> provider;
  final List<Widget> Function(T data, MyClubs mine) builder;

  /// 스크롤해도 아래에 남는 버튼. null을 주면 그리지 않는다.
  final Widget? Function(T data)? bottom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(provider), mine = ref.watch(myClubsProvider);
    final error = data.error ?? mine.error;
    return BackScaffold(
      title: title,
      body: switch ((data, mine)) {
        // 보는 동안 부원에서 빠졌으면 앞서 받은 것을 보이지 않는다
        (AsyncValue(value: final data?, hasError: false), AsyncValue(value: final mine?)) => Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(provider);
                  ref.invalidate(myClubsProvider);
                  await ref.read(myClubsProvider.future).then((_) {}, onError: (_) {});
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpace.s20),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  children: builder(data, mine),
                ),
              ),
            ),
            if (bottom?.call(data) case final bottom?)
              Padding(padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s12), child: bottom),
          ],
        ),
        _ when error is AppException && const {400, 404}.contains(error.statusCode) => MessageView(
          scene: SolidScene.lost,
          title: '$what 찾지 못했어요',
          message: error.message,
        ),
        _ when error != null => MessageView.error(
          title: '$what 불러오지 못했어요',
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
