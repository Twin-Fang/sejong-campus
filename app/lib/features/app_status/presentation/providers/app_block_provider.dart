import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app_status_providers.dart';
import '../../domain/entities/app_status.dart';

/// 앱을 막는 까닭.
sealed class AppBlock {
  const AppBlock();
}

class MaintenanceBlock extends AppBlock {
  const MaintenanceBlock(this.maintenance);

  final Maintenance maintenance;
}

class UpdateBlock extends AppBlock {
  const UpdateBlock({required this.message, required this.storeUrl});

  final String message;
  final String? storeUrl;
}

/// 앱을 막을 까닭이 없으면 null이다. 점검 중에는 업데이트해도 쓸 수 없으므로 점검을 먼저 알린다.
final appBlockProvider = FutureProvider<AppBlock?>((ref) async {
  final repository = ref.watch(appStatusRepositoryProvider);
  final status = await repository.getStatus();
  if (status.maintenance case final maintenance?) return MaintenanceBlock(maintenance);
  if (isOlderVersion(await repository.getInstalledVersion(), status.minVersion)) {
    return UpdateBlock(message: status.updateMessage, storeUrl: status.storeUrl);
  }
  return null;
});
