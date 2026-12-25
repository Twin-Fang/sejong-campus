import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/line_icon.dart';
import '../pages/chat_list_page.dart' show chatIconPath;
import '../providers/chat_rooms_provider.dart';

/// 본체 탭 머리줄의 채팅 버튼. 로그인하지 않았으면 보이지 않는다. 읽지 않은 메시지가 있으면 점을 붙인다.
class ChatButton extends ConsumerStatefulWidget {
  const ChatButton({super.key});

  @override
  ConsumerState<ChatButton> createState() => _ChatButtonState();
}

class _ChatButtonState extends ConsumerState<ChatButton> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(hasUnreadChatProvider));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    await context.push('/chat');
    if (mounted) ref.invalidate(hasUnreadChatProvider);
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(sessionTokenProvider) == null) return const SizedBox.shrink();
    final hasUnread = ref.watch(hasUnreadChatProvider).value ?? false;
    return IconButton(
      tooltip: hasUnread ? '채팅, 읽지 않은 메시지가 있어요' : '채팅',
      onPressed: _open,
      icon: Badge(
        isLabelVisible: hasUnread,
        smallSize: 8,
        backgroundColor: context.colors.fgBrand,
        child: const LineIcon(chatIconPath),
      ),
    );
  }
}
