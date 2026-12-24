import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_radius.dart';
import '../theme/app_space.dart';

/// 불러오는 동안 내용이 들어갈 자리를 채우는 덩어리. 웹(SEED)처럼 빛이 왼쪽에서 오른쪽으로 지나간다.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width = double.infinity, this.height = 16, this.radius = AppRadius.r2});

  final double width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final _shimmer = AnimationController(vsync: this, duration: AppMotion.shimmer);
  late final _position = CurvedAnimation(parent: _shimmer, curve: AppMotion.easing);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _shimmer.reset();
    } else if (!_shimmer.isAnimating) {
      _shimmer.repeat();
    }
  }

  @override
  void dispose() {
    _position.dispose();
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = context.colors.bgNeutralWeak;
    final light = Color.alphaBlend(context.colors.skeletonLight, base);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _position,
        builder: (_, _) => Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            // 빛이 왼쪽 밖(-1)에서 오른쪽 밖(1)까지 간다
            gradient: LinearGradient(
              colors: [base, light, light, base],
              stops: const [0, .46, .54, 1],
              transform: _Slide(_position.value * 2 - 1),
            ),
          ),
        ),
      ),
    );
  }
}

class _Slide extends GradientTransform {
  const _Slide(this.portion);

  final double portion;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * portion, 0, 0);
}

/// 글 한 줄. [portion]은 남은 폭에서 차지하는 비율이다.
class SkeletonLine extends StatelessWidget {
  const SkeletonLine(this.portion, {super.key, this.height = 14});

  final double portion;
  final double height;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    widthFactor: portion,
    alignment: Alignment.centerLeft,
    child: Skeleton(height: height),
  );
}

/// 목록의 한 줄. 왼쪽에 사진이나 로고([leading]), 오른쪽 끝에 짧은 글([trailing])이 있을 수 있다.
class SkeletonRow extends StatelessWidget {
  const SkeletonRow({super.key, this.leading, this.isRound = false, this.lines = const [.8, .45], this.trailing});

  final double? leading;
  final bool isRound;
  final List<double> lines;
  final double? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
    child: Row(
      spacing: AppSpace.s16,
      children: [
        if (leading case final size?) Skeleton(width: size, height: size, radius: isRound ? size / 2 : AppRadius.r3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s10,
            children: [
              for (final (index, portion) in lines.indexed) SkeletonLine(portion, height: index == 0 ? 18 : 14),
            ],
          ),
        ),
        if (trailing case final width?) Skeleton(width: width, height: 14),
      ],
    ),
  );
}

/// 화면 하나를 채우는 스켈레톤. 화면보다 길면 아래가 잘리고, 화면 낭독기는 불러오고 있다고만 읽는다.
class SkeletonPage extends StatelessWidget {
  const SkeletonPage({super.key, required this.children, this.padding = const EdgeInsets.all(AppSpace.s20)});

  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '불러오고 있어요',
    child: ListView(physics: const NeverScrollableScrollPhysics(), padding: padding, children: children),
  );
}

/// 줄이 이어지는 목록. [header]는 목록 위의 찾기 칸이나 제목 자리다.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.row = const SkeletonRow(), this.header = const []});

  final Widget row;
  final List<Widget> header;

  @override
  Widget build(BuildContext context) => SkeletonPage(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s4),
    children: [
      ...header,
      for (var index = 0; index < 8; index++) ...[if (index > 0) const Divider(), row],
    ],
  );
}

/// 찾기 칸과 고르는 버튼들. 찾기 칸이 없는 화면은 [hasSearch]를 끈다.
class SkeletonFilter extends StatelessWidget {
  const SkeletonFilter({super.key, this.hasSearch = true});

  final bool hasSearch;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpace.s16,
      children: [
        if (hasSearch) const Skeleton(height: 52, radius: AppRadius.r3),
        const Wrap(
          spacing: AppSpace.s8,
          children: [
            Skeleton(width: 60, height: 40, radius: AppRadius.r3),
            Skeleton(width: 76, height: 40, radius: AppRadius.r3),
            Skeleton(width: 68, height: 40, radius: AppRadius.r3),
          ],
        ),
      ],
    ),
  );
}

/// 이름표와 값이 나란한 줄들.
class SkeletonFacts extends StatelessWidget {
  const SkeletonFacts({super.key, this.count = 4});

  final int count;

  @override
  Widget build(BuildContext context) => Column(
    spacing: AppSpace.s14,
    children: [
      for (var index = 0; index < count; index++)
        Row(
          spacing: AppSpace.s20,
          children: [
            const Skeleton(width: 60, height: 14),
            Expanded(child: SkeletonLine(index.isEven ? .7 : .5)),
          ],
        ),
    ],
  );
}

/// 글 하나를 읽는 화면. [top]은 제목 위의 사진이나 포스터 자리다.
class SkeletonDetail extends StatelessWidget {
  const SkeletonDetail({super.key, this.top, this.facts = 0});

  final Widget? top;
  final int facts;

  @override
  Widget build(BuildContext context) => SkeletonPage(
    children: [
      if (top case final top?) ...[
        Align(alignment: Alignment.centerLeft, child: top),
        const SizedBox(height: AppSpace.s20),
      ],
      const SkeletonLine(.75, height: 26),
      const SizedBox(height: AppSpace.s12),
      const SkeletonLine(.45),
      const SizedBox(height: AppSpace.s28),
      if (facts > 0) ...[SkeletonFacts(count: facts), const SizedBox(height: AppSpace.s28)],
      for (final portion in const [1.0, .95, 1.0, .6]) ...[
        SkeletonLine(portion, height: 16),
        const SizedBox(height: AppSpace.s10),
      ],
    ],
  );
}

/// 제목이 있는 묶음이 이어지는 화면.
class SkeletonSections extends StatelessWidget {
  const SkeletonSections({super.key});

  @override
  Widget build(BuildContext context) => SkeletonPage(
    children: [
      for (var index = 0; index < 3; index++) ...[
        const SkeletonLine(.4, height: 22),
        const SizedBox(height: AppSpace.s8),
        const SkeletonRow(),
        const Divider(),
        const SkeletonRow(),
        const SizedBox(height: AppSpace.s24),
      ],
    ],
  );
}

/// 적는 칸이 이어지는 화면.
class SkeletonForm extends StatelessWidget {
  const SkeletonForm({super.key});

  @override
  Widget build(BuildContext context) => SkeletonPage(
    children: [
      for (final height in const [52.0, 52.0, 120.0, 52.0]) ...[
        const SkeletonLine(.25),
        const SizedBox(height: AppSpace.s8),
        Skeleton(height: height, radius: AppRadius.r3),
        const SizedBox(height: AppSpace.s24),
      ],
    ],
  );
}
