import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../me/presentation/widgets/summary_rows.dart';
import '../../domain/entities/admin.dart';
import '../admin_lock.dart';
import '../providers/admin_providers.dart';

/// 내 정보에서 관리 화면으로 들어가는 줄. 등록한 관리자에게만 보인다.
class AdminEntry extends ConsumerWidget {
  const AdminEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminPendingProvider), total = async.value?.total;
    return SummaryLine(
      label: '관리',
      value: total != null
          ? (total == 0 ? '처리할 일을 모두 끝냈어요' : '처리할 일이 $total건 있어요')
          : async.hasError && !async.isLoading
          ? '불러오지 못했어요'
          : null,
      onTap: () => context.push(adminHome),
    );
  }
}
