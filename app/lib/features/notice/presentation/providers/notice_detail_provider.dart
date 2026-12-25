import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../domain/entities/notice.dart';
import '../../domain/entities/notice_detail.dart';
import '../../notice_providers.dart';

/// 공지 상세. 로그인이 바뀌면 다시 받고, 로그인한 채 열면 열어 본 기록을 남긴다.
final noticeDetailProvider = FutureProvider.autoDispose.family<NoticeDetail, String>((ref, id) async {
  final loggedIn = ref.watch(sessionTokenProvider) != null;
  final repository = ref.watch(noticeRepositoryProvider);
  final detail = await repository.getNotice(id, loggedIn: loggedIn);
  if (loggedIn) unawaited(repository.recordView(id));
  return detail;
});

final similarNoticesProvider = FutureProvider.autoDispose.family<List<Notice>, String>(
  (ref, id) => ref.watch(noticeRepositoryProvider).getSimilar(id),
);
