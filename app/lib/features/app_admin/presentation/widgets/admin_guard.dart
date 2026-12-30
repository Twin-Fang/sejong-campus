import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../domain/entities/admin_permission.dart';
import '../admin_lock.dart';
import '../providers/admin_providers.dart';
import 'admin_parts.dart';

/// [needs] 가운데 하나라도 있어야 [child]를 보인다. 없으면 없는 주소와 똑같이 보인다.
class AdminGuard extends ConsumerWidget {
  const AdminGuard({super.key, required this.needs, required this.child});

  final Set<AdminPermission> needs;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AdminLoader(
    title: '관리',
    value: ref.watch(adminMeProvider),
    onRetry: () => ref.invalidate(adminMeProvider),
    builder: (me) => me.canAny(needs) ? child : const _Missing(),
  );
}

class _Missing extends StatelessWidget {
  const _Missing();

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '관리',
    body: MessageView(
      scene: SolidScene.lost,
      title: '화면을 찾지 못했어요',
      message: '주소를 다시 확인하거나 관리 첫 화면에서 시작해 보세요.',
      actionLabel: '관리 첫 화면으로 가기',
      onAction: () => context.go(adminHome),
    ),
  );
}
