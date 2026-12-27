import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';

/// 비슷한 글을 기다리는 시간. 답이 늦으면 못 찾았다는 안내를 더 미루지 않는다.
const similarTimeout = Duration(seconds: 5);

/// 글자로는 맞지 않지만 뜻이 비슷한 글. 글자로 찾은 글 아래에 더한다.
extension SimilarPosts<T> on AsyncValue<List<T>> {
  // 로그인이 바뀐 직후에는 앞 학생의 글을 보이지 않는다
  bool get waiting => isLoading && (!hasValue || isReloading);

  /// 받지 못해도 글자로 찾은 글이 있어 알리지 않는다.
  List<T> get found => waiting ? const [] : value ?? const [];
}

/// 비슷한 글 위의 제목. [alone]이면 글자로 찾은 글이 없다.
class SimilarTitle extends StatelessWidget {
  const SimilarTitle({super.key, required this.count, required this.alone});

  final int count;
  final bool alone;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s28, bottom: AppSpace.s8),
    child: Semantics(
      header: true,
      child: Text(
        alone ? '대신 비슷한 글 $count개를 찾았어요' : '비슷한 글도 $count개 있어요',
        style: Theme.of(context).textTheme.titleLarge,
      ),
    ),
  );
}
