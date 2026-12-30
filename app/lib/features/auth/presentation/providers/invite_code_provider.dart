import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth_providers.dart';

/// 초대 링크로 와서 가입하는 동안 들고 있는 코드. 없으면 비어 있다.
final inviteCodeProvider = NotifierProvider<InviteCodeNotifier, String>(InviteCodeNotifier.new);

class InviteCodeNotifier extends Notifier<String> {
  @override
  String build() => '';

  void keep(String code) => state = code;
}

/// 코드가 맞는지와, 처음 가입하면 받는 크레딧.
final inviteCheckProvider = FutureProvider.autoDispose.family<({bool valid, int amount}), String>(
  (ref, code) => ref.watch(authRepositoryProvider).checkInviteCode(code),
);
