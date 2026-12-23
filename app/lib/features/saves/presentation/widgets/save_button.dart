import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/notice_snack_bar.dart';
import '../../../../router/locations.dart';
import '../../../notice/domain/entities/notice.dart';
import '../providers/saves_provider.dart';

/// 책갈피 버튼. 로그인 전에 누르면 로그인부터 한다.
class SaveButton extends ConsumerWidget {
  const SaveButton({super.key, required this.notice});

  final Notice notice;

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool saved) async {
    if (ref.read(sessionTokenProvider) == null) {
      context.push(loginLocation());
      return;
    }
    // 저장한 공지 화면에서는 푸는 즉시 이 버튼이 사라지므로, 알림은 남아 있는 화면에 띄운다
    final stable = Navigator.of(context).context;
    String? message;
    try {
      if (await ref.read(savesProvider.notifier).setSaved(notice, saved: !saved)) {
        message = saved ? '저장을 풀었어요' : '저장했어요';
      }
    } catch (error) {
      message = errorMessageOf(error);
    }
    if (message != null && stable.mounted) showNotice(stable, message);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saves = ref.watch(savesProvider);
    final saved = !saves.isReloading && (saves.value?.any((n) => n.id == notice.id) ?? false);
    final color = saved ? context.colors.fgBrand : context.colors.fgSubtle;
    return IconButton(
      tooltip: saved ? '저장했어요. 누르면 저장을 풀어요' : '저장하기',
      onPressed: () => _toggle(context, ref, saved),
      icon: SvgPicture.string(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="${saved ? '#000' : 'none'}" stroke="#000" '
        'stroke-width="2" stroke-linecap="round" stroke-linejoin="round">'
        '<path d="M7.5 4h9A1.5 1.5 0 0 1 18 5.5V20l-6-4-6 4V5.5A1.5 1.5 0 0 1 7.5 4Z"/></svg>',
        width: 24,
        height: 24,
        excludeFromSemantics: true,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      ),
    );
  }
}
