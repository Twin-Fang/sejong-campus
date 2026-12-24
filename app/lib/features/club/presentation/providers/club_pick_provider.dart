import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/club.dart';

/// 홈에서 고른 분과. 같은 분과를 다시 골라도 새로 고른 것으로 보게 값이 아니라 객체로 견준다.
class ClubPick {
  ClubPick([this.division]);

  final ClubDivision? division;
}

/// 찾기 탭이 시작하는 조건. 동아리에서 나가면 잊는다.
final clubPickProvider = NotifierProvider.autoDispose<ClubPickNotifier, ClubPick>(ClubPickNotifier.new);

class ClubPickNotifier extends Notifier<ClubPick> {
  @override
  ClubPick build() => ClubPick();

  void pick(ClubDivision division) => state = ClubPick(division);
}
