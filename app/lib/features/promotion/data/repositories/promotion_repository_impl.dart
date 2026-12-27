import 'dart:typed_data';

import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/promotion.dart';
import '../../domain/repositories/promotion_repository.dart';
import '../datasources/promotion_remote_data_source.dart';
import '../models/promotion_models.dart';

class PromotionRepositoryImpl implements PromotionRepository {
  const PromotionRepositoryImpl(this._remote);

  final PromotionRemoteDataSource _remote;

  @override
  Future<Promotions> getPromotions() => guardRequest(() async => promotionsFromJson(await _remote.get('')));

  @override
  Future<Promotion> getPromotion(String id) =>
      guardRequest(() async => promotionFromJson(await _remote.get(_promotion(id))));

  @override
  Future<void> apply(String id) => guardRequest(() => _remote.send('POST', '${_promotion(id)}/entries'));

  @override
  Future<void> cancelEntry(String id) => guardRequest(() => _remote.send('DELETE', '${_promotion(id)}/entries/me'));

  @override
  Future<bool> press(String id) =>
      guardRequest(() async => (await _remote.post('${_promotion(id)}/press'))['state'] == 'WON');

  @override
  Future<void> setAlarm(String id, bool on) =>
      guardRequest(() => _remote.send(on ? 'PUT' : 'DELETE', '${_promotion(id)}/alarm'));

  @override
  Future<void> claimGifticon(String id) => guardRequest(() => _remote.send('POST', '${_promotion(id)}/gifticon'));

  @override
  Future<Gifticon> getGifticon(String id) =>
      guardRequest(() async => gifticonFromJson(await _remote.get('${_promotion(id)}/gifticon')));

  @override
  Future<Uint8List> getGifticonImage(String id) =>
      guardRequest(() => _remote.download('${_promotion(id)}/gifticon/image'));

  @override
  Future<void> setGifticonUsed(String id, bool used) =>
      guardRequest(() => _remote.send('PUT', '${_promotion(id)}/gifticon/used', {'used': used}));

  @override
  Future<void> saveReceiver(String id, PrizeReceiver receiver) => guardRequest(
    () => _remote.send('PUT', '${_promotion(id)}/receiver', {
      'name': receiver.name,
      'phone': receiver.phone,
      'address': receiver.address,
    }),
  );
}

String _promotion(String id) => '/${Uri.encodeComponent(id)}';
