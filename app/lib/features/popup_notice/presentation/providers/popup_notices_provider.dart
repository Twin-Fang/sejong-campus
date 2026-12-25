import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/settings/app_settings.dart';
import '../../domain/entities/popup_notice.dart';

/// 이번에 앱을 켜고 아직 띄우지 않은 공지. 앱을 켤 때 한 번만 받고, 받지 못하면 띄우지 않는다.
final popupNoticesProvider = AsyncNotifierProvider<PopupNotices, List<PopupNotice>>(PopupNotices.new);

class PopupNotices extends AsyncNotifier<List<PopupNotice>> {
  @override
  Future<List<PopupNotice>> build() async {
    final settings = ref.read(appSettingsProvider);
    final response = await ref.read(dioProvider).get<List<dynamic>>('/api/app/popup-notices');
    return [
      for (final json in response.data!.cast<Map<String, dynamic>>())
        if (!settings.isPopupHidden(json['id'] as String))
          (
            id: json['id'] as String,
            title: json['title'] as String,
            body: json['body'] as String,
            url: json['url'] as String?,
          ),
    ];
  }

  /// 띄울 공지를 하나 꺼낸다. 꺼낸 공지는 앱을 다시 켤 때까지 나오지 않는다.
  PopupNotice take() {
    final [first, ...rest] = state.requireValue;
    state = AsyncData(rest);
    return first;
  }
}
