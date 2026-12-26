import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/format.dart';
import '../../../core/theme/app_haptics.dart';
import '../../../core/widgets/notice_toast.dart';
import '../../auth/presentation/providers/me_provider.dart';
import '../me_providers.dart';
import 'providers/me_data_providers.dart';

/// 미션이나 크레딧 이벤트의 크레딧을 받고 알린다. [id]가 null이면 받을 수 있는 것을 모두 받는다.
Future<void> claimMission(BuildContext context, WidgetRef ref, String? id) async {
  try {
    final amount = await ref.read(meRepositoryProvider).claimMission(id);
    if (!context.mounted) return;
    if (amount > 0) AppHaptics.success();
    amount > 0
        ? showNotice(context, '${commaText(amount)} 크레딧을 받았어요.')
        : showNotice(context, '이미 받았거나 끝난 미션이에요.', kind: NoticeKind.undone);
    // 남은 크레딧, 내역, 머리줄, 미션을 다시 받는다
    ref.invalidate(meProvider);
    ref.invalidate(creditProvider);
    ref.invalidate(missionsProvider);
    // 받은 미션의 버튼이 바뀐 뒤에 다시 누를 수 있게 한다. 다시 받지 못한 것은 그 구역이 알린다
    await ref.read(missionsProvider.future).then<void>((_) {}, onError: (_) {});
  } catch (error) {
    if (context.mounted) showErrorNotice(context, errorMessageOf(error));
  }
}
