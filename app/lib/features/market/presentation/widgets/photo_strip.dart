import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../domain/entities/market_item.dart';

/// 옆으로 넘기는 글의 사진들.
class PhotoStrip extends StatelessWidget {
  const PhotoStrip({super.key, required this.title, required this.images});

  static const _size = 272.0;

  final String title;
  final List<MarketImage> images;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _size,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
      itemCount: images.length,
      separatorBuilder: (_, _) => const SizedBox(width: AppSpace.s8),
      itemBuilder: (_, index) => ZoomPhoto(url: images[index].url, label: '$title 사진 ${index + 1}', size: _size),
    ),
  );
}

/// 누르면 크게 보고 손가락으로 늘려 보는 사진.
class ZoomPhoto extends StatelessWidget {
  const ZoomPhoto({super.key, required this.url, required this.label, required this.size});

  final String url;
  final String label;
  final double size;

  void _open(BuildContext context) => showDialog<void>(
    context: context,
    builder: (context) => Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: InteractiveViewer(
                child: Image.network(url, fit: BoxFit.contain, semanticLabel: label),
              ),
            ),
            Positioned(
              top: AppSpace.s8,
              right: AppSpace.s8,
              child: CloseButton(color: AppColors.onSolid, onPressed: () => Navigator.pop(context)),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: () => _open(context),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.r4),
        child: Container(
          width: size,
          height: size,
          color: context.colors.bgNeutralWeak,
          child: Image.network(url, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
        ),
      ),
    ),
  );
}
