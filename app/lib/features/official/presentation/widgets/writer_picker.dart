import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../club/presentation/widgets/club_sheet.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../domain/entities/official.dart';
import '../../official_providers.dart';
import '../providers/official_data_providers.dart';
import 'official_logo.dart';

const _checkPath = 'M5 12.5l4.5 4.5L19 7.5';
const _downPath = 'M6 9l6 6 6-6';

/// 고른 이름. 내 이름이면 [account]가 null이다.
typedef Writer = ({OfficialAccount? account});

/// 내 이름과 맡은 단체 가운데 고르는 창. 고르지 않고 닫으면 null이다.
Future<Writer?> showWriterSheet(BuildContext context, {required String title, required OfficialAccount? selected}) =>
    showAppBottomSheet<Writer>(
      context,
      builder: (_) => _WriterSheet(title: title, selected: selected),
    );

class _WriterSheet extends ConsumerWidget {
  const _WriterSheet({required this.title, required this.selected});

  final String title;
  final OfficialAccount? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider).value;
    Widget row(Widget face, String name, String about, OfficialAccount? account) => MergeSemantics(
      child: Semantics(
        button: true,
        selected: account?.id == selected?.id,
        child: InkWell(
          onTap: () {
            AppHaptics.select();
            Navigator.pop(context, (account: account));
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
            child: Row(
              spacing: AppSpace.s12,
              children: [
                face,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(keepWords(name), style: Theme.of(context).textTheme.bodyLarge),
                      Text(about, style: Theme.of(context).textTheme.bodyMedium),
                    ],
                  ),
                ),
                if (account?.id == selected?.id) LineIcon(_checkPath, color: context.colors.fgBrand, strokeWidth: 2.6),
              ],
            ),
          ),
        ),
      ),
    );
    return ClubSheet(
      title: title,
      children: [
        row(AvatarImage(me?.avatar ?? Avatar.gate, size: 44), me?.name ?? '내 이름', '내 이름', null),
        for (final account in ref.watch(writableOfficialsProvider))
          row(OfficialLogo(name: account.name, url: account.logoUrl, size: 44), account.name, account.role, account),
      ],
    );
  }
}

/// 누구 이름으로 올리는지 보이는 줄. 단체로 바꾸면 대표색이 된다. 맡은 단체가 없으면 그리지 않는다.
class WriterRow extends ConsumerWidget {
  const WriterRow({super.key, required this.selected, required this.onChanged, this.isDark = false});

  final OfficialAccount? selected;
  final ValueChanged<OfficialAccount?> onChanged;

  /// 스토리처럼 어두운 화면이면 참이다.
  final bool isDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = selected, me = ref.watch(meProvider).value;
    if (account == null && ref.watch(writableOfficialsProvider).isEmpty) return const SizedBox.shrink();
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    final ink = account != null || isDark ? AppColors.onSolid : colors.fgNeutral;
    Future<void> pick() async {
      final picked = await showWriterSheet(context, title: '누구 이름으로 올릴까요?', selected: account);
      if (picked != null && context.mounted) onChanged(picked.account);
    }

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: account != null
              ? colors.fgBrand
              : isDark
              ? AppColors.onSolid.withValues(alpha: .14)
              : colors.bgNeutralWeak,
          borderRadius: BorderRadius.circular(AppRadius.r3),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: pick,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s10),
              child: Row(
                spacing: AppSpace.s12,
                children: [
                  if (account == null)
                    AvatarImage(me?.avatar ?? Avatar.gate, size: 40)
                  else
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.onSolid),
                      child: OfficialLogo(name: account.name, url: account.logoUrl, size: 36),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          keepWords(account == null ? '내 이름으로 올려요' : '공식 계정으로 올려요'),
                          style: textTheme.labelSmall?.copyWith(color: ink),
                        ),
                        Text(
                          keepWords(account?.name ?? me?.name ?? '내 이름'),
                          style: textTheme.bodyLarge?.copyWith(color: ink, fontWeight: AppFont.bold),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '바꾸기',
                    // 누구 이름인지 보이는 자리를 남긴다
                    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                    style: textTheme.labelLarge?.copyWith(color: ink),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 댓글 칸 앞의 얼굴. 누르면 이름을 바꾼다. 맡은 단체가 없으면 그리지 않는다.
class CommenterButton extends ConsumerWidget {
  const CommenterButton({super.key, required this.selected, required this.onChanged});

  static const _size = 40.0;

  final OfficialAccount? selected;
  final ValueChanged<OfficialAccount?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = selected, me = ref.watch(meProvider).value;
    if (account == null && ref.watch(writableOfficialsProvider).isEmpty) return const SizedBox.shrink();
    Future<void> pick() async {
      final picked = await showWriterSheet(context, title: '누구 이름으로 남길까요?', selected: account);
      if (picked != null && context.mounted) onChanged(picked.account);
    }

    return Semantics(
      container: true,
      button: true,
      label: '${account?.name ?? me?.name} 이름으로 남겨요. 누르면 바꿔요',
      excludeSemantics: true,
      onTap: pick,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: pick,
        child: SizedBox.square(
          dimension: 48,
          child: Stack(
            alignment: Alignment.center,
            children: [
              account == null
                  ? AvatarImage(me?.avatar ?? Avatar.gate, size: _size)
                  : OfficialLogo(name: account.name, url: account.logoUrl, size: _size),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 18,
                  height: 18,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: context.colors.fgNeutral),
                  child: const LineIcon(_downPath, size: 12, color: AppColors.onSolid, strokeWidth: 3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 단체의 이름으로 올려도 되는지 묻는다.
Future<bool> confirmAsAccount(BuildContext context, OfficialAccount account, {required bool story}) =>
    showConfirmDialog(
      context,
      title: '${account.name} 이름으로 올릴까요?',
      message: '모든 학생에게 ${account.name} ${story ? '스토리로 보여요.' : '글로 보이고, 알림을 켠 학생에게 알려요.'} 내 이름은 다른 학생에게 보이지 않아요.',
      confirmLabel: '올리기',
    );

/// 쓰는 사이에 단체에서 빠졌거나 계정이 멈췄다고 알린다. 내 이름으로 바꾸기로 하면 참이다.
Future<bool> askToWriteAsMe(BuildContext context, OfficialAccount account) => showConfirmDialog(
  context,
  title: '${account.name} 이름으로 올릴 수 없어요',
  message: '조금 전에 운영자에서 빠졌거나 계정이 멈췄어요. 적은 글과 사진은 그대로 있어요. 내 이름으로 바꾸면 이어서 올릴 수 있어요.',
  confirmLabel: keepWords('내 이름으로 바꾸기'),
);

/// 올리기 직전에 아직 그 단체의 이름으로 올릴 수 있는지 다시 확인한다. 확인하지 못했으면 알리고 null이다.
Future<bool?> checkWritable(BuildContext context, WidgetRef ref, OfficialAccount account) async {
  bool? writable;
  await attempt(context, () async {
    final mine = await ref.read(officialRepositoryProvider).getMine();
    writable = mine.any((it) => it.id == account.id && it.open);
  });
  if (writable == false) ref.invalidate(myOfficialsProvider);
  return writable;
}
