import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../community/presentation/community_tab.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../me/presentation/widgets/detail_layout.dart' show currentOf;
import '../../domain/entities/official.dart';
import '../providers/official_data_providers.dart';

/// 단체 하나를 받아서 보이는 화면. 멈췄거나 차단한 계정과 없는 계정은 서버가 구분해 알려 주지 않는다.
/// 받은 뒤에는 [builder]가 머리줄까지 그린다.
class OfficialView extends StatelessWidget {
  const OfficialView({super.key, required this.id, required this.title, required this.builder});

  final String id;
  final String title;
  final Widget Function(OfficialProfile account) builder;

  Widget _frame(Widget body) => BackScaffold(title: title, body: body);

  @override
  Widget build(BuildContext context) => CommunityGate(
    frame: _frame,
    builder: (_) => Consumer(
      builder: (context, ref, _) {
        final async = ref.watch(officialProfileProvider(id)), error = async.isLoading ? null : async.error;
        // 주소가 계정 번호 모양이 아니면 400이다. 앞에서 받은 것이 있어도 보이지 않는다
        if (error is AppException && const {400, 404}.contains(error.statusCode)) {
          return _frame(
            MessageView(
              scene: SolidScene.lost,
              title: '지금은 볼 수 없는 계정이에요',
              message: '주소를 다시 확인하거나 피드에서 다른 소식을 볼 수 있어요.',
              actionLabel: '피드로 가기',
              onAction: () => context.go(CommunityTab.feed.path),
            ),
          );
        }
        if (currentOf(async) case final account?) return builder(account);
        return _frame(
          error == null
              ? const SkeletonPage(
                  children: [
                    SkeletonRow(leading: 76, isRound: true, lines: [.5, .35]),
                    SkeletonLine(1),
                  ],
                )
              : MessageView.error(
                  error,
                  title: '계정을 불러오지 못했어요',
                  onRetry: () => ref.invalidate(officialProfileProvider(id)),
                ),
        );
      },
    ),
  );
}
