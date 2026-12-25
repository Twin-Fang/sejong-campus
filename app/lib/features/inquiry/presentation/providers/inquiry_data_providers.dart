import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../domain/entities/inquiry.dart';
import '../../inquiry_providers.dart';

// 학생마다 다른 자료라 모두 autoDispose이고, 로그인이 바뀌면 다시 받는다

const _pageSize = 20;

final inquiriesProvider = AsyncNotifierProvider.autoDispose<InquiriesNotifier, Inquiries>(InquiriesNotifier.new);

class InquiriesNotifier extends AsyncNotifier<Inquiries> {
  @override
  Future<Inquiries> build() {
    ref.watch(sessionTokenProvider);
    return ref.watch(inquiryRepositoryProvider).getInquiries(_pageSize);
  }

  Future<void> loadMore() async {
    final next = await ref.read(inquiryRepositoryProvider).getInquiries(state.requireValue.items.length + _pageSize);
    if (ref.mounted) state = AsyncData(next);
  }
}

final inquiryProvider = FutureProvider.autoDispose.family<Inquiry, String>((ref, id) {
  ref.watch(sessionTokenProvider);
  return ref.watch(inquiryRepositoryProvider).getInquiry(id);
});

final inquiryImageProvider = FutureProvider.autoDispose.family<Uint8List, ({String inquiryId, String imageId})>(
  (ref, key) => ref.watch(inquiryRepositoryProvider).getImage(key.inquiryId, key.imageId),
);
