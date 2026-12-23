import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/links/open_link.dart';
import '../../auth/presentation/ask_login.dart';
import '../domain/entities/app_feature.dart';

void openFeature(BuildContext context, WidgetRef ref, AppFeature feature) {
  switch (feature.kind) {
    // 탭은 위에 쌓인 전체 메뉴를 닫으며 옮겨 간다
    case FeatureKind.tab:
      context.go(feature.path);
    case FeatureKind.screen:
      context.push(feature.path);
    case FeatureKind.memberScreen:
      pushAfterLogin(context, ref, feature.path);
    case FeatureKind.web:
      openOnWeb(context, feature.path);
  }
}
