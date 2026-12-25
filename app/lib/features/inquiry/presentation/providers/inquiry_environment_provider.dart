import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/device_name.dart';
import '../../../settings/settings_providers.dart';
import '../../domain/entities/inquiry.dart';
import '../last_screen.dart';

final inquiryEnvironmentProvider = FutureProvider.autoDispose<InquiryEnvironment>(
  (ref) async =>
      (client: await ref.watch(appVersionProvider.future), device: await readDeviceName(), screen: lastScreen),
);
