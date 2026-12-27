import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../review/domain/entities/course_review.dart' show Paged;
import 'admin_parts.dart';

/// 쪽마다 이어 받는 목록을 줄로 그린다. [pages]는 받은 쪽이고, 마지막 쪽이 아니면 "더 보기"가 있다.
List<Widget> pagedRows<T>({
  required List<AsyncValue<Paged<T>>> pages,
  required String empty,
  required Widget Function(T item) row,
  required VoidCallback onMore,
  required VoidCallback onRetry,
}) {
  final last = pages.last;
  return [
    for (final page in pages)
      for (final item in page.value?.items ?? <T>[]) ...[row(item), const Divider()],
    if (last.value case final page?) ...[
      if (pages.length == 1 && page.items.isEmpty) AdminNote(empty),
      if (pages.length < page.totalPages)
        Padding(
          padding: const EdgeInsets.all(AppSpace.s20),
          child: AppButton(label: '더 보기', neutral: true, onPressed: onMore),
        ),
    ] else
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
        child: last.hasError && !last.isLoading
            ? SectionFailed('목록을 불러오지 못했어요. ${errorMessageOf(last.error!)}', onRetry: onRetry)
            : const Column(children: [SkeletonRow(), SkeletonRow(), SkeletonRow()]),
      ),
  ];
}
