import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/links/school_app.dart';
import '../app_status_providers.dart';

/// 출석할 수 있게 세종대 앱을 연다. 앱이 없거나 여는 주소를 모르면 false다.
Future<bool> openAttendance(ProviderContainer container) async {
  if (defaultTargetPlatform == TargetPlatform.android) return openSchoolApp(null);
  try {
    return await openSchoolApp((await container.read(appStatusRepositoryProvider).getStatus()).schoolAppUrl);
  } on AppException {
    return false;
  }
}
