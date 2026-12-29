import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/qr_scanner.dart';
import '../../../club/presentation/widgets/club_invitation_view.dart';
import '../../../group_chat/presentation/widgets/invitation_view.dart';
import '../../../meet/presentation/widgets/meet_invitation_view.dart';
import '../widgets/friend_code_view.dart';

/// 친구의 QR과 팀 채팅방, 약속, 동아리의 초대 QR, 미니게임과 퀴즈 방의 QR을 찍는다.
class QrScanPage extends StatefulWidget {
  const QrScanPage({super.key});

  @override
  State<QrScanPage> createState() => _QrScanPageState();
}

class _QrScanPageState extends State<QrScanPage> {
  /// 찍은 것을 묻는 동안에는 더 읽지 않는다.
  bool _asking = false;

  /// 우리 QR이 아니라고 이미 알린 것. 카메라가 계속 비추고 있어 되풀이해서 알리지 않는다.
  String? _rejected;

  Future<void> _read(String text) async {
    if (_asking || text == _rejected) return;
    // 미니게임과 퀴즈는 방에서 이름을 물으므로 바로 연다
    if (readRoomQr(text) case final path?) {
      _asking = true;
      AppHaptics.success();
      context.pushReplacement(path);
      return;
    }
    final uri = readOurQr(text);
    if (uri == null) {
      _rejected = text;
      showErrorNotice(context, '세종캠퍼스 QR이 아니에요. 친구, 채팅방, 약속, 동아리, 미니게임, 퀴즈의 QR을 찍어 주세요.');
      return;
    }
    _asking = true;
    AppHaptics.success();
    final code = uri.queryParameters['code']!;
    final next = await showAppBottomSheet<String>(
      context,
      builder: (sheet) => switch (uri.path) {
        '/friends/add' => FriendCodeView(
          code: code,
          onClose: () => Navigator.pop(sheet),
          onAdded: () => Navigator.pop(sheet, '/friends'),
        ),
        '/meets/join' => MeetInvitationView(
          code: code,
          onClose: () => Navigator.pop(sheet),
          onJoined: (meetId) => Navigator.pop(sheet, '/meets/$meetId'),
        ),
        '/clubs/join' => ClubInvitationView(
          code: code,
          onClose: () => Navigator.pop(sheet),
          onOpen: (path) => Navigator.pop(sheet, path),
        ),
        _ => InvitationView(
          code: code,
          onClose: () => Navigator.pop(sheet),
          onJoined: (roomId) => Navigator.pop(sheet, '/chat/$roomId'),
        ),
      },
    );
    if (!mounted) return;
    if (next != null) {
      // 이 화면은 친구 화면에서 열려, 친구 목록은 뒤로 가면 있다
      if (next == '/friends' && context.canPop()) {
        context.pop();
      } else if (next == myClubsPath) {
        context.go(next);
      } else {
        context.pushReplacement(next);
      }
      return;
    }
    _asking = false;
  }

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: 'QR 찍기',
    body: Column(
      children: [
        Expanded(
          child: QrScanner(
            hint: '친구, 채팅방, 약속, 동아리, 미니게임, 퀴즈의 QR을 맞춰 주세요',
            failedMessage: '친구에게 내 QR을 보여 주거나 이름으로 찾을 수 있어요.',
            onRead: _read,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
          child: AppButton(label: '내 QR 보여 주기', neutral: true, onPressed: () => context.pushReplacement('/friends/qr')),
        ),
      ],
    ),
  );
}
