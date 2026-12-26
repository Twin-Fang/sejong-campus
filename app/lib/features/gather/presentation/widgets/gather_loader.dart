import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/domain/entities/me.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/gathering.dart';
import '../gather_labels.dart';
import '../pages/gathering_page.dart' show GatheringGone;
import '../providers/gather_data_providers.dart';

/// 글을 먼저 받아야 하는 화면(지원하기, 고르기, 고치기)의 틀. 받는 동안과 받지 못했을 때를 대신 그린다.
/// [mineOnly]면 내가 올린 글일 때만 연다.
class GatherLoader extends StatelessWidget {
  const GatherLoader({super.key, required this.id, required this.title, required this.builder, this.mineOnly = false});

  final String id;
  final String title;
  final bool mineOnly;
  final Widget Function(Me me, GatherDetail detail) builder;

  @override
  Widget build(BuildContext context) {
    Widget framed(Widget body) => BackScaffold(title: title, body: body);
    return CommunityGate(
      failed: '같이 하기를 불러오지 못했어요',
      frame: framed,
      builder: (me) => Consumer(
        builder: (context, ref, _) {
          final provider = gatherDetailProvider(id);
          final found = ref.watch(provider);
          final detail = currentOf(found);
          void close() => context.canPop() ? context.pop() : context.go(gatherPath);
          if (detail != null) {
            return mineOnly && !detail.item.isMine
                ? framed(GatheringGone(title: '내가 올린 글만 열 수 있어요', onClose: close))
                : builder(me, detail);
          }
          if (found.isLoading || !found.hasError) return framed(const SkeletonForm());
          return framed(switch (found.error) {
            AppException(statusCode: 400 || 404) => GatheringGone(onClose: close),
            final error => MessageView.error(error!, title: '글을 불러오지 못했어요', onRetry: () => ref.invalidate(provider)),
          });
        },
      ),
    );
  }
}
