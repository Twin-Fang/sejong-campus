import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../home/presentation/widgets/home_section.dart';
import '../../../intro/presentation/widgets/intro_art.dart';
import '../../banner_providers.dart';
import '../../domain/entities/app_banner.dart';

const _least = 112.0;
const _touch = 44.0;

/// 이만큼 보여야 한 번 봤다고 센다.
const _half = .5;

/// 그림이 차지하는 폭.
const _photoPart = .4;

/// 배너 자리 하나. 여럿이면 손으로 넘기고 저절로 넘어가지 않는다. 걸린 것이 없거나 받지 못하면 여백까지 두지 않는다.
class BannerSlot extends ConsumerStatefulWidget {
  const BannerSlot(this.place, {super.key, required this.padding, this.divided = false});

  final BannerPlace place;
  final EdgeInsets padding;

  /// 홈의 구역처럼 굵은 선으로 앞 구역과 나눈다.
  final bool divided;

  @override
  ConsumerState<BannerSlot> createState() => _BannerSlotState();
}

class _BannerSlotState extends ConsumerState<BannerSlot> {
  final _pages = PageController();
  final _slot = GlobalKey();

  /// 화면을 한 번 여는 동안 배너마다 한 번만 센다.
  final _counted = <String>{};
  int _at = 0;
  bool _isShown = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 홈은 계속 살아 있어, 다른 화면에 가려졌다가 다시 보이면 화면을 새로 연 것으로 친다
    final isShown = TickerMode.valuesOf(context).enabled;
    if (_isShown == isShown) return;
    _isShown = isShown;
    if (!isShown) return;
    _counted.clear();
    _watch();
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// 스크롤하거나 위 구역이 늦게 차서 자리가 밀려도 알 수 있게, 화면을 새로 그릴 때마다 얼마나 보이는지 본다.
  void _watch() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !_isShown) return;
    _count();
    _watch();
  });

  void _count() {
    final banners = ref.read(bannersProvider(widget.place)).value ?? const [];
    if (banners.every((it) => _counted.contains(it.id)) || !_pages.hasClients) return;
    final box = _slot.currentContext?.findRenderObject() as RenderBox?;
    final page = _pages.page;
    if (box == null || !box.hasSize || page == null) return;
    final viewport = RenderAbstractViewport.of(box) as RenderBox;
    final shown = viewport.localToGlobal(Offset.zero) & viewport.size;
    // 떠 있는 하단 메뉴에 가린 만큼은 보이지 않는다
    final bottom = shown.bottom - MediaQuery.paddingOf(context).bottom;
    final top = box.localToGlobal(Offset.zero).dy;
    final visible = (top + box.size.height).clamp(shown.top, bottom) - top.clamp(shown.top, bottom);
    for (final (index, banner) in banners.indexed) {
      final part = visible / box.size.height * (1 - (page - index).abs());
      if (part < _half || !_counted.add(banner.id)) continue;
      // 횟수를 못 세도 화면은 그대로 쓴다
      ref.read(bannerRepositoryProvider).addImpression(banner.id).ignore();
    }
  }

  void _open(AppBanner banner) {
    ref.read(bannerRepositoryProvider).addClick(banner.id).ignore();
    openLink(context, banner.url);
  }

  void _next(int count) {
    final next = (_at + 1) % count, duration = AppMotion.of(context, AppMotion.normal);
    duration == Duration.zero
        ? _pages.jumpToPage(next)
        : _pages.animateToPage(next, duration: duration, curve: AppMotion.standard);
  }

  @override
  Widget build(BuildContext context) {
    final banners = ref.watch(bannersProvider(widget.place)).value ?? const [];
    if (banners.isEmpty) return const SizedBox.shrink();
    // 다시 받은 것이 줄었으면 마지막 것에 있다
    final at = _at.clamp(0, banners.length - 1);
    final slot = MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.6,
      child: Builder(
        builder: (context) => SizedBox(
          key: _slot,
          height: _heightOf(context),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.r4),
            child: Stack(
              children: [
                PageView(
                  controller: _pages,
                  onPageChanged: (page) => setState(() => _at = page),
                  children: [
                    for (final banner in banners)
                      _BannerFace(banner, isMany: banners.length > 1, onTap: () => _open(banner)),
                  ],
                ),
                if (banners.length > 1)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: _NextButton(at: at, count: banners.length, onTap: () => _next(banners.length)),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: '새 소식',
      child: Container(
        padding: widget.padding,
        decoration: widget.divided
            ? BoxDecoration(
                border: Border(top: BorderSide(color: context.colors.bgBasement, width: 8)),
              )
            : null,
        child: slot,
      ),
    );
  }
}

/// 큰 글자에서는 두 줄로 자르지 않고 네 줄까지 보인다.
int _linesOf(BuildContext context) => usesLargeText(context) ? 4 : 2;

double _heightOf(BuildContext context) {
  final text = MediaQuery.textScalerOf(context).scale(20 + 26.0 * _linesOf(context));
  return text + AppSpace.s40 > _least ? text + AppSpace.s40 : _least;
}

class _BannerFace extends StatelessWidget {
  const _BannerFace(this.banner, {required this.isMany, required this.onTap});

  final AppBanner banner;
  final bool isMany;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (letters, color) = switch (banner.art) {
      BannerArt.pink => ('SJ', AppColors.artPink),
      BannerArt.yellow => ('GSN', AppColors.artYellow),
      BannerArt.blue => ('GE', AppColors.artBlue),
      BannerArt.purple => ('ON', AppColors.artPurple),
    };
    final imageUrl = banner.imageUrl;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: imageUrl == null ? color : context.colors.bgNeutralWeak,
          child: InkWell(
            onTap: onTap,
            child: LayoutBuilder(
              builder: (context, box) => Row(
                children: [
                  const SizedBox(width: AppSpace.s20),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (banner.smallText.isNotEmpty)
                          Text(
                            keepWords(banner.smallText),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(height: 20 / 14, fontWeight: AppFont.semibold),
                          ),
                        Text(
                          keepWords(banner.title),
                          maxLines: _linesOf(context),
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleLarge?.copyWith(height: 26 / 18, fontWeight: AppFont.extraBold),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.s12),
                  if (imageUrl == null)
                    Padding(
                      padding: EdgeInsets.only(right: isMany ? AppSpace.s24 : AppSpace.s12),
                      child: LetterRow(letters, height: letters.length > 2 ? 46 : 58),
                    )
                  else
                    Image.network(
                      imageUrl,
                      width: box.maxWidth * _photoPart,
                      height: box.maxHeight,
                      fit: BoxFit.cover,
                      cacheHeight: (box.maxHeight * MediaQuery.devicePixelRatioOf(context)).round(),
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 몇 번째 배너인지. 누르면 다음으로 넘기고, 끝에서는 처음으로 돌아간다.
class _NextButton extends StatelessWidget {
  const _NextButton({required this.at, required this.count, required this.onTap});

  final int at;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '다음 배너 보기, $count개 가운데 ${at + 1}번째',
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: _touch, minHeight: _touch),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s2),
            decoration: const ShapeDecoration(color: Colors.black54, shape: StadiumBorder()),
            child: Text(
              '${at + 1}/$count',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.onSolid,
                fontWeight: AppFont.semibold,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
