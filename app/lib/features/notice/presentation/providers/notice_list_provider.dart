import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/notice.dart';
import '../../domain/entities/notice_category.dart';
import '../../notice_providers.dart';

/// 분류별 공지 목록. null은 모든 분류다.
final noticeListProvider = FutureProvider.autoDispose.family<List<Notice>, NoticeCategory?>(
  (ref, category) => ref.watch(noticeRepositoryProvider).getNotices(category: category),
);
