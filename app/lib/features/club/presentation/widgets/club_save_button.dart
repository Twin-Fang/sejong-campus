import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/ask_login.dart';
import '../../../saves/presentation/widgets/save_button.dart';
import '../../club_providers.dart';
import '../providers/club_data_providers.dart';

/// 동아리 책갈피. 로그인 전에 누르면 로그인한 뒤에 이어서 저장한다.
class ClubSaveButton extends ConsumerWidget {
  const ClubSaveButton({super.key, required this.clubId});

  final String clubId;

  Future<void> _change(ProviderContainer container, BuildContext page, {required bool saved}) async {
    String message;
    var kind = saved ? NoticeKind.done : NoticeKind.undone;
    try {
      await container.read(clubRepositoryProvider).setSaved(clubId, saved: saved);
      container.invalidate(myClubsProvider);
      message = saved ? '저장했어요' : '저장을 풀었어요';
    } catch (error) {
      AppHaptics.error();
      message = errorMessageOf(error);
      kind = NoticeKind.error;
    }
    if (page.mounted) showNotice(page, message, kind: kind);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(myClubsProvider).value?.saved.contains(clubId) ?? false;
    return BookmarkButton(
      saved: saved,
      onPressed: () {
        final container = ProviderScope.containerOf(context), page = Navigator.of(context).context;
        if (ref.read(sessionTokenProvider) == null) {
          askLogin(
            context,
            title: '로그인하고 저장해 보세요',
            message: '저장한 동아리의 모집 시작과 마감을 알려 드려요.',
            onLoggedIn: () => _change(container, page, saved: true),
          );
          return;
        }
        AppHaptics.light();
        _change(container, page, saved: !saved);
      },
    );
  }
}
