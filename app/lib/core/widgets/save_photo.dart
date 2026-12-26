import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../links/open_settings.dart';
import 'confirm_dialog.dart';
import 'notice_toast.dart';

const _channel = MethodChannel('sejongcampus/photo');

/// 그림을 사진첩에 바로 넣는다. iOS는 처음에 넣기만 하는 권한을 묻고, 거절했으면 설정으로 가는 길을 보인다.
Future<void> savePhoto(BuildContext context, Uint8List png) async {
  try {
    await _channel.invokeMethod<void>('save', png);
    if (context.mounted) showNotice(context, '사진첩에 저장했어요');
  } on PlatformException catch (error) {
    if (!context.mounted) return;
    if (error.code != 'DENIED') return showErrorNotice(context, '사진첩에 저장하지 못했어요. 저장 공간을 확인하고 다시 시도해 주세요.');
    final toSettings = await showConfirmDialog(
      context,
      title: '사진 추가를 허용하면 저장할 수 있어요',
      message: '휴대폰 설정에서 세종캠퍼스의 사진을 허용해 주세요. 사진첩에 넣기만 하고 사진을 보지 않아요.',
      confirmLabel: '설정 열기',
    );
    if (toSettings) await openAppSettings();
  }
}
