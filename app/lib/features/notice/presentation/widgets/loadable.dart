import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';

/// 화면의 한 구역이 따로 불러오고 따로 실패하게 한다. 다시 받지 못해도 보던 값은 두고 알리기만 한다.
class Loadable<T> extends StatefulWidget {
  const Loadable({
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

  /// 없으면 서버가 알려 준 까닭을 보인다.
  final String? errorText;

  /// 없으면 덩어리 세 줄이다.
  final Widget? loading;

  @override
  State<Loadable<T>> createState() => _LoadableState<T>();
}

class _LoadableState<T> extends State<Loadable<T>> {
  @override
  void didUpdateWidget(Loadable<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final value = widget.value;
    if (!oldWidget.value.isLoading || value.isLoading || !value.hasError || !value.hasValue) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showErrorNotice(context, widget.errorText ?? errorMessageOf(value.error!));
    });
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    // 로그인이 바뀐 직후에는 앞의 값을 보이지 않는다
    if (value.hasValue && !value.isReloading) return widget.builder(value.requireValue);
    if (value.hasError && !value.isLoading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.errorText ?? errorMessageOf(value.error!),
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: context.colors.fgMuted),
          ),
          AppLinkButton(label: '다시 시도하기', onPressed: widget.onRetry),
        ],
      );
    }
    return widget.loading ??
        const Column(
          spacing: AppSpace.s12,
          children: [Skeleton(height: 20), Skeleton(height: 20), Skeleton(height: 20)],
        );
  }
}
