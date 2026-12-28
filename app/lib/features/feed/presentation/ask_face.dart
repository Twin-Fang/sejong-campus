import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/auth_providers.dart';
import '../../auth/domain/entities/avatar.dart';
import 'photo_tools.dart';
import 'story_ask.dart';

const _side = 336;

/// 질문 스티커에 그릴 학생의 얼굴. 사진을 받지 못하면 캐릭터다.
Future<AskFace> loadAskFace(BuildContext context, ProfileFace face) async {
  final container = ProviderScope.containerOf(context, listen: false);
  if (face.photo case final path?) {
    try {
      final bytes = await container.read(profilePhotoProvider(path).future);
      return (image: await decodePhoto(bytes, _side), letter: '', isPhoto: true);
    } on Exception {
      // 아래에서 캐릭터를 쓴다
    }
  }
  final asset = await rootBundle.load(face.character.asset);
  return (image: await decodePhoto(asset.buffer.asUint8List(), _side), letter: '', isPhoto: false);
}
