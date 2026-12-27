import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../photo_tools.dart';

/// 손가락으로 옮기고 키워 남길 자리를 정한다. 사진이 칸 밖으로 비지 않는다.
/// 사진이나 비율이 바뀌면 새로 만들도록 key를 준다.
class CropView extends StatefulWidget {
  const CropView({super.key, required this.photo, required this.size, required this.onCrop});

  static const _maxZoom = 4.0;

  final PhotoDraft photo;

  /// 칸의 크기. 가로와 세로의 비가 자를 비율이다.
  final Size size;
  final ValueChanged<Rect> onCrop;

  @override
  State<CropView> createState() => _CropViewState();
}

class _CropViewState extends State<CropView> {
  late final TransformationController _controller;

  /// 손을 대고 있는지. 그동안만 가는 선을 보인다.
  bool _isMoving = false;

  /// 키우지 않았을 때 칸을 꽉 채우는 사진의 크기.
  late final Size _photo;

  @override
  void initState() {
    super.initState();
    final box = widget.size, aspect = widget.photo.aspect;
    final width = max(box.width, box.height * aspect);
    _photo = Size(width, width / aspect);
    final crop = widget.photo.crop ?? centerCrop(aspect, box.aspectRatio);
    final zoom = max(1.0, box.width / (crop.width * _photo.width));
    _controller = TransformationController(
      Matrix4.identity()
        ..translateByDouble(-crop.left * _photo.width * zoom, -crop.top * _photo.height * zoom, 0, 1)
        ..scaleByDouble(zoom, zoom, 1, 1),
    )..addListener(_onMove);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onMove() {
    final shown = _controller.toScene(Offset.zero) & (widget.size / _controller.value.getMaxScaleOnAxis());
    widget.onCrop(
      Rect.fromLTRB(
        max(0, shown.left / _photo.width),
        max(0, shown.top / _photo.height),
        min(1, shown.right / _photo.width),
        min(1, shown.bottom / _photo.height),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: '사진 자르기. 두 손가락으로 키우고 옮길 수 있어요',
    child: SizedBox.fromSize(
      size: widget.size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          InteractiveViewer(
            transformationController: _controller,
            constrained: false,
            minScale: 1,
            maxScale: CropView._maxZoom,
            onInteractionStart: (_) => setState(() => _isMoving = true),
            onInteractionEnd: (_) => setState(() => _isMoving = false),
            child: SizedBox.fromSize(
              size: _photo,
              child: Image.memory(
                widget.photo.bytes,
                fit: BoxFit.fill,
                cacheWidth: (_photo.width * MediaQuery.devicePixelRatioOf(context)).round(),
                gaplessPlayback: true,
                excludeFromSemantics: true,
              ),
            ),
          ),
          IgnorePointer(
            child: AnimatedOpacity(
              opacity: _isMoving ? 1 : 0,
              duration: AppMotion.of(context, AppMotion.fast),
              child: const CustomPaint(painter: _GridPainter()),
            ),
          ),
        ],
      ),
    ),
  );
}

/// 셋으로 나누는 가는 선.
class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()..color = AppColors.onSolid.withValues(alpha: .7);
    for (final at in const [1 / 3, 2 / 3]) {
      canvas
        ..drawLine(Offset(size.width * at, 0), Offset(size.width * at, size.height), pen)
        ..drawLine(Offset(0, size.height * at), Offset(size.width, size.height * at), pen);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => false;
}
