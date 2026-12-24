import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_space.dart';
import 'app_button.dart';
import 'back_scaffold.dart';
import 'notice_toast.dart';

/// 서버에서 받은 파일.
typedef LoadedFile = ({String name, String contentType, Uint8List bytes});

/// 사진을 크게 보고 저장한다.
Future<void> showImageViewer(BuildContext context, LoadedFile file) =>
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(builder: (_) => _ImageViewer(file: file)));

class _ImageViewer extends StatelessWidget {
  const _ImageViewer({required this.file});

  final LoadedFile file;

  @override
  Widget build(BuildContext context) {
    return BackScaffold(
      title: file.name,
      onBack: () => Navigator.pop(context),
      body: Column(
        children: [
          Expanded(
            child: InteractiveViewer(maxScale: 6, child: Center(child: Image.memory(file.bytes))),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: AppButton(label: '저장하기', onPressed: () => saveFile(context, file)),
          ),
        ],
      ),
    );
  }
}

/// 저장할 곳은 기기의 저장 창에서 고른다.
Future<void> saveFile(BuildContext context, LoadedFile file) async {
  try {
    final saved = await FilePicker.saveFile(fileName: file.name, bytes: file.bytes, mimeType: file.contentType);
    if (saved != null && context.mounted) showNotice(context, '파일을 저장했어요');
  } on PlatformException {
    if (context.mounted) showErrorNotice(context, '파일을 저장하지 못했어요. 잠시 뒤 다시 시도해 주세요.');
  }
}
