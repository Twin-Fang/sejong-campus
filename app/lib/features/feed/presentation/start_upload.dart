import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/notice_toast.dart';
import '../../community/presentation/widgets/choice_sheet.dart';
import '../../official/domain/entities/official.dart';
import '../../official/presentation/providers/official_data_providers.dart';
import 'photo_tools.dart';
import 'providers/upload_provider.dart';

/// 한 글에 올리는 사진 수. 서버(FilePurpose.FEED_IMAGE)와 같다.
const maxFeedPhotos = 10;

/// 올리는 화면에 넘기는 것. 단체의 프로필에서 왔을 때만 [account]가 미리 골라져 있다.
typedef PickedUpload = ({List<PhotoDraft> photos, OfficialAccount? account});

/// 어디에 올릴지 먼저 고른다.
Future<void> chooseUpload(BuildContext context, WidgetRef ref, {OfficialAccount? account}) async {
  final story = await showChoiceSheet(
    context,
    title: '어디에 올릴까요?',
    choices: const [
      (value: false, label: '피드', detail: '프로필에 계속 남아요'),
      (value: true, label: '스토리', detail: '24시간 동안만 보여요'),
    ],
  );
  if (story != null && context.mounted) await startUpload(context, ref, story: story, account: account);
}

/// 사진을 고르고 올리는 화면을 연다. 앞의 것이 아직 있으면 먼저 끝내게 한다.
Future<void> startUpload(BuildContext context, WidgetRef ref, {required bool story, OfficialAccount? account}) async {
  if (ref.read(uploadProvider(story)) case final upload?) {
    showNotice(
      context,
      upload.error == null ? '앞의 사진을 올리고 있어요. 끝나면 올릴 수 있어요.' : '앞의 사진을 먼저 다시 올리거나 그만둬 주세요.',
      kind: NoticeKind.info,
    );
    return;
  }
  final photos = await pickPhotoDrafts(context, max: story ? 1 : maxFeedPhotos);
  if (photos.isEmpty || !context.mounted) return;
  // 그사이 단체를 맡았거나 빠졌을 수 있다
  ref.invalidate(myOfficialsProvider);
  await context.push(
    story ? '/community/stories/new' : '/community/feed/new',
    extra: (photos: photos, account: account),
  );
}
