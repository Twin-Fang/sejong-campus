import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/links/open_settings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../club/presentation/widgets/club_invitation_view.dart';
import '../../../group_chat/presentation/widgets/invitation_view.dart';
import '../../../meet/presentation/widgets/meet_invitation_view.dart';
import '../widgets/friend_code_view.dart';

const _windowSize = 260.0;

/// 친구의 QR과 팀 채팅방, 약속, 동아리의 초대 QR을 찍는다.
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

  /// 카메라를 켜지 못했다. 설정에 다녀오면 다시 켠다.
  bool _failed = false;
  int _attempt = 0;
  late final _lifecycle = AppLifecycleListener(
    onShow: () {
      if (_failed) setState(_restart);
    },
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _restart() {
    _failed = false;
    _attempt++;
  }

  Future<void> _read(String? text) async {
    if (_asking || text == null || text == _rejected) return;
    final uri = readOurQr(text);
    if (uri == null) {
      _rejected = text;
      showErrorNotice(context, '세종캠퍼스 QR이 아니에요. 친구, 채팅방, 약속, 동아리의 QR을 찍어 주세요.');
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
          child: MobileScanner(
            key: ValueKey(_attempt),
            onDetect: (found) => _read(found.barcodes.firstOrNull?.rawValue),
            placeholderBuilder: (_) => const ColoredBox(color: Colors.black, child: SizedBox.expand()),
            overlayBuilder: (_, _) => const _Frame(),
            errorBuilder: (_, error) {
              _failed = true;
              return _CameraFailed(isDenied: error.errorCode == MobileScannerErrorCode.permissionDenied);
            },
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

/// QR을 맞출 네모와 안내.
class _Frame extends StatelessWidget {
  const _Frame();

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.s20,
      children: [
        Container(
          width: _windowSize,
          height: _windowSize,
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.onSolid, width: 3),
            borderRadius: BorderRadius.circular(AppRadius.r6),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14, vertical: AppSpace.s8),
          decoration: ShapeDecoration(color: Colors.black.withValues(alpha: .55), shape: const StadiumBorder()),
          child: Text(
            '친구, 채팅방, 약속, 동아리의 QR을 맞춰 주세요',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.onSolid, fontWeight: AppFont.bold),
          ),
        ),
      ],
    ),
  );
}

class _CameraFailed extends StatelessWidget {
  const _CameraFailed({required this.isDenied});

  final bool isDenied;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ColoredBox(
      color: context.colors.bgDefault,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.s32),
          child: Column(
            spacing: AppSpace.s8,
            children: [
              Text(
                keepWords(isDenied ? '카메라를 켜면 QR을 찍을 수 있어요' : '지금은 카메라를 열지 못했어요'),
                textAlign: TextAlign.center,
                style: textTheme.titleLarge,
              ),
              Text(
                keepWords(isDenied ? '휴대폰 설정에서 세종캠퍼스의 카메라를 허용해 주세요.' : '친구에게 내 QR을 보여 주거나 이름으로 찾을 수 있어요.'),
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium,
              ),
              if (isDenied) ...[
                const SizedBox(height: AppSpace.s12),
                const AppButton(label: '설정 열기', compact: true, onPressed: openAppSettings),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
