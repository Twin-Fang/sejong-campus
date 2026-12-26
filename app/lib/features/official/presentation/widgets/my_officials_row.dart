import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../club/presentation/widgets/club_parts.dart';
import '../../../me/presentation/widgets/detail_layout.dart' show currentOf;
import '../../domain/entities/official.dart';
import '../official_labels.dart';
import '../providers/official_data_providers.dart';
import 'official_logo.dart';

/// 맡은 계정으로 가는 줄. 맡은 단체가 없으면 보이지 않는다.
class MyOfficialsRow extends ConsumerWidget {
  const MyOfficialsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = currentOf(ref.watch(myOfficialsProvider)) ?? const <OfficialAccount>[], first = mine.firstOrNull;
    if (first == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s8),
      child: ClubTapRow(
        title: '맡은 계정',
        about: mine.length > 1 ? '${first.name} 외 ${mine.length - 1}개' : first.name,
        lead: OfficialLogo(name: first.name, url: first.logoUrl, size: 44),
        onTap: () => context.push(accountsPath),
      ),
    );
  }
}
