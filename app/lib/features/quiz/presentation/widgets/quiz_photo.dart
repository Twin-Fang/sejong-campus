import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../game/presentation/game_labels.dart' show removePath;
import '../../quiz_providers.dart';

/// 문제 사진. 누르면 크게 보인다. [path]는 서버가 준 주소다.
class QuizPhoto extends ConsumerStatefulWidget {
  const QuizPhoto(this.path, {super.key, required this.height});

  final String path;
  final double height;

  @override
  ConsumerState<QuizPhoto> createState() => _QuizPhotoState();
}

class _QuizPhotoState extends ConsumerState<QuizPhoto> {
  Route<void>? _zoom;
  NavigatorState? _navigator;

  @override
  void dispose() {
    // 크게 보는 동안 다음 문제로 넘어가면 함께 닫는다. 화면을 그리는 도중이라 다 그린 뒤에 닫는다
    final zoom = _zoom, navigator = _navigator;
    if (zoom != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (zoom.isActive) navigator!.removeRoute(zoom);
      });
    }
    super.dispose();
  }

  Future<void> _open(Uint8List bytes) async {
    final navigator = _navigator = Navigator.of(context, rootNavigator: true);
    // 화면을 덮는 창이라 뒤의 방은 계속 움직인다
    final zoom = _zoom = DialogRoute<void>(
      context: context,
      useSafeArea: false,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: context.colors.fgNeutral,
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(maxScale: 6, child: Image.memory(bytes, semanticLabel: '문제 사진')),
            ),
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.s8),
                  child: IconButton(
                    tooltip: '닫기',
                    onPressed: () => Navigator.pop(context),
                    icon: const LineIcon(removePath, size: 28, color: AppColors.onSolid),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await navigator.push(zoom);
    _zoom = null;
  }

  @override
  Widget build(BuildContext context) {
    final provider = quizPhotoProvider(widget.path), async = ref.watch(provider), bytes = async.value;
    if (bytes == null) {
      return async.hasError && !async.isLoading
          ? SectionFailed('사진을 불러오지 못했어요.', onRetry: () => ref.invalidate(provider))
          : Skeleton(height: widget.height, radius: AppRadius.r3);
    }
    return Semantics(
      button: true,
      label: '문제 사진 크게 보기',
      child: GestureDetector(
        onTap: () => _open(bytes),
        child: Container(
          width: double.infinity,
          height: widget.height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: context.colors.bgNeutralWeak,
            borderRadius: BorderRadius.circular(AppRadius.r3),
          ),
          child: Image.memory(bytes, excludeFromSemantics: true, gaplessPlayback: true),
        ),
      ),
    );
  }
}
