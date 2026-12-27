import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/promotion_remote_data_source.dart';
import 'data/repositories/promotion_repository_impl.dart';
import 'domain/entities/promotion.dart';
import 'domain/repositories/promotion_repository.dart';

final promotionRepositoryProvider = Provider<PromotionRepository>(
  (ref) => PromotionRepositoryImpl(PromotionRemoteDataSource(ref.watch(dioProvider))),
);

final promotionsProvider = FutureProvider.autoDispose<Promotions>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.watch(promotionRepositoryProvider).getPromotions();
});

/// 당첨한 기프티콘. 화면을 닫으면 버린다. 번호가 없으면 그림([image])으로 받은 것이다.
final gifticonProvider = FutureProvider.autoDispose.family<({Gifticon gifticon, Uint8List? image}), String>((
  ref,
  id,
) async {
  ref.watch(sessionTokenProvider);
  final repository = ref.watch(promotionRepositoryProvider);
  final gifticon = await repository.getGifticon(id);
  return (gifticon: gifticon, image: gifticon.code == null ? await repository.getGifticonImage(id) : null);
});
