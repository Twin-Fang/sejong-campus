import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/ask_login.dart';
import '../../../notice/domain/entities/notice.dart';
import '../providers/saves_provider.dart';

/// 책갈피 버튼. 로그인 전에 누르면 로그인한 뒤에 이어서 저장한다.
class SaveButton extends ConsumerWidget {
  const SaveButton({super.key, required this.notice});

  final Notice notice;

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool saved) async {
    if (ref.read(sessionTokenProvider) == null) {
      final container = ProviderScope.containerOf(context);
      final page = Navigator.of(context).context;
      return askLogin(
        context,
        title: '로그인하고 저장해 보세요',
        message: '저장한 공지는 마감이 가까운 순서로 모아 드려요.',
        onLoggedIn: () => _save(container, page, saved: true),
      );
    }
    AppHaptics.light();
    // 저장한 공지 화면에서는 푸는 즉시 이 버튼이 사라지므로, 알림은 남아 있는 화면에 띄운다
    final stable = Navigator.of(context).context;
    await _save(ProviderScope.containerOf(context), stable, saved: !saved);
  }

  Future<void> _save(ProviderContainer container, BuildContext stable, {required bool saved}) async {
    String? message;
    var kind = saved ? NoticeKind.done : NoticeKind.undone;
    try {
      if (await container.read(savesProvider.notifier).setSaved(notice, saved: saved)) {
        message = saved ? '저장했어요' : '저장을 풀었어요';
      }
    } catch (error) {
      AppHaptics.error();
      message = errorMessageOf(error);
      kind = NoticeKind.error;
    }
    if (message != null && stable.mounted) showNotice(stable, message, kind: kind);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saves = ref.watch(savesProvider);
    final saved = !saves.isReloading && (saves.value?.any((n) => n.id == notice.id) ?? false);
    return BookmarkButton(saved: saved, onPressed: () => _toggle(context, ref, saved));
  }
}

/// 책갈피 모양 버튼. 무엇을 저장하는지는 [onPressed]가 정한다.
class BookmarkButton extends StatelessWidget {
  const BookmarkButton({super.key, required this.saved, required this.onPressed});

  final bool saved;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = saved ? context.colors.fgBrand : context.colors.fgSubtle;
    return IconButton(
      tooltip: saved ? '저장했어요. 누르면 저장을 풀어요' : '저장하기',
      onPressed: onPressed,
      icon: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotion.normal),
        switchInCurve: AppMotion.bounce,
        transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
        child: SvgPicture.string(
          key: ValueKey(saved),
          '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="${saved ? '#000' : 'none'}" stroke="#000" '
          'stroke-width="2" stroke-linecap="round" stroke-linejoin="round">'
          '<path d="M7.5 4h9A1.5 1.5 0 0 1 18 5.5V20l-6-4-6 4V5.5A1.5 1.5 0 0 1 7.5 4Z"/></svg>',
          width: 24,
          height: 24,
          excludeFromSemantics: true,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        ),
      ),
    );
  }
}
