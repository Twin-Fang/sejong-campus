import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

/// 기기의 사진을 고른다. 서버는 JPG, PNG, WEBP만 받는다.
/// iOS는 HEIC를 JPG로 바꿔 받고, Android는 다시 압축해 크기를 줄인다.
Future<List<PlatformFile>> pickPhotos() {
  final ios = defaultTargetPlatform == TargetPlatform.iOS;
  return FilePicker.pickFiles(
    type: FileType.image,
    // ponytail: iOS의 큰 원본은 5MB를 넘을 수 있고 그때는 서버가 까닭을 알려 준다. 잦으면 올리기 전에 줄인다
    compressionQuality: ios ? 0 : 80,
    darwinOptions: ios
        ? const DarwinOptions(assetRepresentationMode: DarwinAssetRepresentationMode.compatible)
        : const DarwinOptions(),
  );
}
