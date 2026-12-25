import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../auth/domain/entities/profile.dart';
import '../widgets/me_view.dart';

/// 내 정보에서 지금 연 하위 화면. 내용은 MePage가, 이름과 뒤로 가기는 머리줄(MainShell)이 그린다.
typedef MeOpen = ({MeView? view, ProfileField? editing});

/// 로그인이 바뀌면 닫힌다.
final meOpenProvider = NotifierProvider<MeOpenNotifier, MeOpen>(MeOpenNotifier.new);

class MeOpenNotifier extends Notifier<MeOpen> {
  @override
  MeOpen build() {
    ref.watch(sessionTokenProvider);
    return (view: null, editing: null);
  }

  void view(MeView view) => state = (view: view, editing: null);

  void edit(ProfileField? field) => state = (view: null, editing: field);

  /// 하고 싶은 일은 학적과 관심 분야에서 열어 그리로 돌아간다.
  void close() => state = (view: state.view == MeView.careerGoal ? MeView.account : null, editing: null);
}
