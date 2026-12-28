import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../notice/presentation/widgets/loadable.dart';

const homeSide = EdgeInsets.symmetric(horizontal: AppSpace.s20);

const _nextPath = 'M9 6l6 6-6 6';

/// 첫 화면에서 따로 받고 따로 실패하는 부분. 옆으로 미는 줄이 화면 끝까지 가도록, 받은 내용의 옆 여백은 [builder]가 둔다.
class HomePart<T> extends StatelessWidget {
  const HomePart({
    super.key,
    required this.value,
    required this.onRetry,
    required this.builder,
    this.errorText,
    this.loading,
  });

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  /// 무엇을 받지 못했는지 알리는 글. 없으면 서버가 알려 준 까닭이다.
  final String? errorText;

  /// 없으면 덩어리 세 줄이다.
  final Widget? loading;

  @override
  Widget build(BuildContext context) => Padding(
    padding: value.hasValue && !value.isReloading
        ? EdgeInsets.zero
        : const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
    child: Loadable(value: value, onRetry: onRetry, errorText: errorText, loading: loading, builder: builder),
  );
}

/// 구역의 제목. [onTap]이 있으면 줄 전체를 눌러 그곳으로 간다.
class HomePartTitle extends StatelessWidget {
  const HomePartTitle({super.key, required this.title, this.description, this.onTap, this.style});

  final String title;
  final String? description;
  final VoidCallback? onTap;

  /// 없으면 테마의 구역 제목이다.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      header: true,
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, AppSpace.s8),
          child: Row(
            spacing: AppSpace.s8,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: style ?? textTheme.titleLarge),
                    if (description case final description?) Text(keepWords(description), style: textTheme.bodyMedium),
                  ],
                ),
              ),
              if (onTap != null) LineIcon(_nextPath, size: 20, color: context.colors.fgSubtle),
            ],
          ),
        ),
      ),
    );
  }
}

/// 옆으로 미는 줄. 화면 끝까지 이어진다.
class HomeRail extends StatelessWidget {
  const HomeRail({super.key, required this.spacing, required this.children, this.side = AppSpace.s20});

  final double spacing;
  final double side;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: EdgeInsets.fromLTRB(side, AppSpace.s8, side, AppSpace.s20),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: spacing, children: children),
  );
}
