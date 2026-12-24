import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/widgets/notice_toast.dart';

const _imageTypes = {'jpg', 'jpeg', 'png', 'webp'};
const _maxImageBytes = 5 * 1024 * 1024;

typedef PickedImage = ({String name, Uint8List bytes});

/// 올릴 수 있는 이미지 한 장을 고른다. 고르지 않았거나 올릴 수 없으면 까닭을 알리고 null이다.
Future<PickedImage?> pickImage(BuildContext context) async {
  try {
    final file = await FilePicker.pickFile(
      type: FileType.image,
      // iPhone의 HEIC 사진을 JPG로 받는다
      darwinOptions: const DarwinOptions(assetRepresentationMode: DarwinAssetRepresentationMode.compatible),
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (!context.mounted) return null;
    if (!_imageTypes.contains(file.extension?.toLowerCase())) {
      showErrorNotice(context, 'JPG, PNG, WebP 이미지를 골라 주세요.');
    } else if (bytes.length > _maxImageBytes) {
      showErrorNotice(context, '5MB 이하 이미지를 골라 주세요.');
    } else {
      return (name: file.name, bytes: bytes);
    }
  } catch (error) {
    debugPrint('이미지를 고르지 못함: ${error.runtimeType}');
    if (context.mounted) showErrorNotice(context, '이미지를 열지 못했어요. 다른 이미지를 골라 주세요.');
  }
  return null;
}
