import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/student_value.dart';
import '../../../event/domain/entities/event.dart';
import '../../domain/entities/official.dart';
import '../../official_providers.dart';

/// 내가 맡은 계정. 멈춘 것도 들어 있다.
final myOfficialsProvider =
    AsyncNotifierProvider.autoDispose<StudentValueNotifier<List<OfficialAccount>>, List<OfficialAccount>?>(
      () => StudentValueNotifier((ref) => ref.read(officialRepositoryProvider).getMine()),
    );

/// 올릴 이름으로 고를 수 있는 계정. 멈춘 계정은 빠진다.
final writableOfficialsProvider = Provider.autoDispose<List<OfficialAccount>>((ref) {
  final mine = ref.watch(myOfficialsProvider);
  return [
    for (final account in (mine.isReloading ? null : mine.value) ?? const <OfficialAccount>[])
      if (account.open) account,
  ];
});

final officialProfileProvider = AsyncNotifierProvider.autoDispose
    .family<StudentValueNotifier<OfficialProfile>, OfficialProfile?, String>(
      (id) => StudentValueNotifier((ref) => ref.read(officialRepositoryProvider).getProfile(id)),
    );

final officialEventsProvider = AsyncNotifierProvider.autoDispose
    .family<StudentValueNotifier<List<EventSummary>>, List<EventSummary>?, String>(
      (id) => StudentValueNotifier((ref) => ref.read(officialRepositoryProvider).getEvents(id)),
    );

final officialOperatorsProvider = AsyncNotifierProvider.autoDispose
    .family<StudentValueNotifier<List<OfficialOperator>>, List<OfficialOperator>?, String>(
      (id) => StudentValueNotifier((ref) => ref.read(officialRepositoryProvider).getOperators(id)),
    );

/// 역할이나 소개를 바꾼 뒤에 부른다.
void refreshOfficial(ProviderContainer container) {
  container
    ..invalidate(myOfficialsProvider)
    ..invalidate(officialProfileProvider)
    ..invalidate(officialOperatorsProvider);
}
