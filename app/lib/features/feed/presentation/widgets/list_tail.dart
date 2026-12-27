import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/skeleton.dart';
import '../providers/feed_data_providers.dart';

/// 목록의 끝. 보이면 다음을 받고, 받지 못하면 다시 받는 버튼을 둔다. 이어 받을 때마다 새로 만들도록 key에 커서를 준다.
class ListTail extends ConsumerStatefulWidget {
  ListTail({required this.query, required String cursor}) : super(key: ValueKey(cursor));

  final FeedQuery query;

  @override
  ConsumerState<ListTail> createState() => _ListTailState();
}

class _ListTailState extends ConsumerState<ListTail> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    // 그리는 도중에는 다른 값을 바꿀 수 없다
    Future.microtask(_load);
  }

  Future<void> _load() async {
    if (!mounted) return;
    if (_failed) setState(() => _failed = false);
    try {
      await ref.read(feedListProvider(widget.query).notifier).loadMore();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpace.s20),
    child: _failed
        ? Center(
            child: AppButton(label: '다음 사진 불러오기', neutral: true, compact: true, onPressed: _load),
          )
        : const Skeleton(height: 56, radius: 16),
  );
}
