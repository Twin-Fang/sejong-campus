import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/market_item.dart';
import '../market_look.dart';

const _closePath = 'M6 6l12 12M18 6 6 18';

/// 글의 사진. 화면 폭의 네모로 한 장씩 넘기고, 누르면 크게 본다.
class MarketGallery extends StatefulWidget {
  const MarketGallery({super.key, required this.title, required this.images});

  final String title;
  final List<MarketImage> images;

  @override
  State<MarketGallery> createState() => _MarketGalleryState();
}

class _MarketGalleryState extends State<MarketGallery> {
  final _pages = PageController();
  int _at = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _open(int index) => Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: AppMotion.of(context, AppMotion.fast),
      reverseTransitionDuration: AppMotion.of(context, AppMotion.fast),
      // 크게 보며 넘긴 사진이 돌아왔을 때도 보인다
      pageBuilder: (_, _, _) =>
          _Viewer(title: widget.title, images: widget.images, from: index, onPage: _pages.jumpToPage),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pages,
            onPageChanged: (page) => setState(() => _at = page),
            itemCount: images.length,
            itemBuilder: (context, index) => Semantics(
              button: true,
              label: '${widget.title} 사진 ${index + 1} 크게 보기',
              child: GestureDetector(
                onTap: () => _open(index),
                child: Hero(
                  tag: images[index].id,
                  flightShuttleBuilder: (_, _, _, _, _) => _photo(images[index], BoxFit.contain),
                  child: ColoredBox(color: context.colors.bgNeutralWeak, child: _photo(images[index], BoxFit.cover)),
                ),
              ),
            ),
          ),
          if (images.length > 1)
            Positioned(
              right: 11,
              bottom: 12,
              child: _Number(at: _at, count: images.length),
            ),
        ],
      ),
    );
  }
}

Widget _photo(MarketImage image, BoxFit fit, [String? label]) => SizedBox.expand(
  child: Image.network(
    image.url,
    fit: fit,
    semanticLabel: label,
    excludeFromSemantics: label == null,
    errorBuilder: (_, _, _) => const SizedBox.shrink(),
  ),
);

/// "1 / 5". 넘길 때마다 읽어 준다.
class _Number extends StatelessWidget {
  const _Number({required this.at, required this.count});

  final int at;
  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: '사진 $count장 중 ${at + 1}번째',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: const ShapeDecoration(color: Color(0x80000000), shape: StadiumBorder()),
      child: Text('${at + 1} / $count', style: MarketText.number),
    ),
  );
}

/// 검은 바탕에서 크게 보기. 옆으로 넘기고 두 손가락으로 늘린다.
class _Viewer extends StatefulWidget {
  const _Viewer({required this.title, required this.images, required this.from, required this.onPage});

  final String title;
  final List<MarketImage> images;
  final int from;
  final ValueChanged<int> onPage;

  @override
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
  late final _pages = PageController(initialPage: widget.from);
  final _zoom = TransformationController();
  late int _at = widget.from;
  bool _isZoomed = false;

  @override
  void dispose() {
    _pages.dispose();
    _zoom.dispose();
    super.dispose();
  }

  void _onPage(int page) {
    _zoom.value = Matrix4.identity();
    setState(() => _at = page);
    widget.onPage(page);
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pages,
            // 늘린 사진을 옮길 때는 다음 사진으로 넘어가지 않는다
            physics: _isZoomed ? const NeverScrollableScrollPhysics() : null,
            onPageChanged: _onPage,
            itemCount: images.length,
            itemBuilder: (_, index) => InteractiveViewer(
              transformationController: index == _at ? _zoom : null,
              maxScale: 4,
              onInteractionEnd: (_) => setState(() => _isZoomed = _zoom.value.getMaxScaleOnAxis() > 1.01),
              child: Hero(
                tag: images[index].id,
                child: _photo(images[index], BoxFit.contain, '${widget.title} 사진 ${index + 1}'),
              ),
            ),
          ),
          SafeArea(
            child: Stack(
              children: [
                SizedBox(
                  width: MarketSize.bar,
                  height: MarketSize.bar,
                  child: IconButton(
                    tooltip: '닫기',
                    onPressed: () => Navigator.pop(context),
                    icon: const LineIcon(_closePath, size: MarketSize.barIcon, color: AppColors.onSolid),
                  ),
                ),
                if (images.length > 1)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s24),
                      child: _Number(at: _at, count: images.length),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
