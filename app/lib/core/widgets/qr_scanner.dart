import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../keep_words.dart';
import '../links/open_settings.dart';
import '../theme/app_colors.dart';
import '../theme/app_font.dart';
import '../theme/app_radius.dart';
import '../theme/app_space.dart';
import 'app_button.dart';

const _windowSize = 260.0;

/// 카메라로 QR을 읽는 자리. 비추고 있는 동안 같은 글도 되풀이해서 [onRead]로 준다.
/// 카메라를 켜지 못하면 까닭을 보이고, 설정에 다녀오면 다시 켠다.
class QrScanner extends StatefulWidget {
  const QrScanner({super.key, required this.hint, required this.failedMessage, required this.onRead});

  /// 네모 아래에 보이는 글.
  final String hint;

  /// 허용했는데도 카메라를 열지 못했을 때 대신 할 수 있는 일.
  final String failedMessage;
  final ValueChanged<String> onRead;

  @override
  State<QrScanner> createState() => _QrScannerState();
}

class _QrScannerState extends State<QrScanner> {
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

  @override
  Widget build(BuildContext context) => MobileScanner(
    key: ValueKey(_attempt),
    onDetect: (found) {
      if (found.barcodes.firstOrNull?.rawValue case final text?) widget.onRead(text);
    },
    placeholderBuilder: (_) => const ColoredBox(color: Colors.black, child: SizedBox.expand()),
    overlayBuilder: (_, _) => _Frame(widget.hint),
    errorBuilder: (_, error) {
      _failed = true;
      return _CameraFailed(
        isDenied: error.errorCode == MobileScannerErrorCode.permissionDenied,
        message: widget.failedMessage,
      );
    },
  );
}

/// QR을 맞출 네모와 안내.
class _Frame extends StatelessWidget {
  const _Frame(this.hint);

  final String hint;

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
            keepWords(hint),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.onSolid, fontWeight: AppFont.bold),
          ),
        ),
      ],
    ),
  );
}

class _CameraFailed extends StatelessWidget {
  const _CameraFailed({required this.isDenied, required this.message});

  final bool isDenied;
  final String message;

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
                keepWords(isDenied ? '휴대폰 설정에서 세종캠퍼스의 카메라를 허용해 주세요.' : message),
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
