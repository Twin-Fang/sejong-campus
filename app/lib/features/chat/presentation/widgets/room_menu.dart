import 'package:flutter/material.dart';

import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/chat.dart';
import '../pages/room_info_page.dart';
import 'chat_theme.dart';
import 'round_button.dart';

const _listPath = 'M5 7h14M5 12h14M5 17h14';

/// 채팅방에서 나갈지 묻는다. "나가기"를 누르면 true다. [message]는 나가면 어떻게 되는지다.
Future<bool> askToLeaveRoom(BuildContext context, String message) =>
    showConfirmDialog(context, title: '채팅방에서 나갈까요?', message: message, confirmLabel: '나가기');

/// 채팅방의 줄 세 개: 방 정보를 화면 전체로 연다. 대화방은 아래에 그대로 있어 보던 자리와 적던 글이 남는다.
class RoomMenu extends StatelessWidget {
  const RoomMenu({
    super.key,
    required this.detail,
    required this.title,
    required this.about,
    required this.invitePath,
    required this.meetPath,
    required this.leaveMessage,
    required this.onLeft,
  });

  final ChatRoomDetail detail;
  final String title;

  /// 이름 아래의 작은 글.
  final String? about;

  /// 사람을 부르는 화면. 부를 수 없는 방이면 null이다.
  final String? invitePath;

  /// 약속을 만드는 화면. 만들 수 없는 방이면 null이다.
  final String? meetPath;

  /// 나가면 어떻게 되는지. 방이 딸린 서비스가 정하고, 스스로 나갈 수 없는 방이면 null을 준다.
  final String? Function() leaveMessage;
  final VoidCallback onLeft;

  void _open(BuildContext context) {
    final leaving = leaveMessage();
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatTheme(
          child: RoomInfoPage(
            opened: detail,
            title: title,
            about: about,
            invitePath: invitePath,
            meetPath: meetPath,
            leaveMessage: leaving,
            onLeft: onLeft,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: '채팅방 정보 보기',
    style: roundButtonStyle(context),
    onPressed: () => _open(context),
    icon: const LineIcon(_listPath, size: 22),
  );
}
