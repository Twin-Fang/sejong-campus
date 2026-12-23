import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../../auth/presentation/providers/me_provider.dart';

/// 학생의 값은 내 정보를 먼저 받으므로, 그것이 실패했으면 함께 다시 받는다.
void retryStudent(WidgetRef ref, ProviderOrFamily provider) {
  if (ref.read(meProvider).hasError) ref.invalidate(meProvider);
  ref.invalidate(provider);
}
