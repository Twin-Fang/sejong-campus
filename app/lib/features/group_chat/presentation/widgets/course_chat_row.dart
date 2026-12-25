import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../../chat/presentation/pages/chat_list_page.dart' show chatIconPath;
import '../../../community/presentation/community_labels.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/group_chat.dart';
import '../../group_chat_providers.dart';

/// 과목 화면의 과목 채팅방 한 줄. 이번 학기에 듣는 과목이 아니면 보이지 않는다.
class CourseChatRow extends ConsumerWidget {
  const CourseChatRow({super.key, required this.courseNumber, required this.section});

  final String courseNumber;
  final String section;

  Future<void> _open(BuildContext context, WidgetRef ref, CourseChat chat) async {
    if (chat.roomId case final roomId?) {
      await context.push('/chat/$roomId');
      return;
    }
    final agreed = await showAppBottomSheet<bool>(context, builder: (_) => _EnterSheet(chat));
    if (agreed != true || !context.mounted) return;
    String? roomId;
    await attempt(context, () async => roomId = await ref.read(groupChatRepositoryProvider).enterCourseChat(chat));
    if (roomId == null || !context.mounted) return;
    ref.invalidate(courseChatsProvider);
    await context.push('/chat/$roomId');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chat = currentOf(ref.watch(courseChatsProvider))
        ?.where((it) => it.courseNumber == courseNumber && it.section == section)
        .firstOrNull;
    if (chat == null) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
      child: Row(
        spacing: AppSpace.s12,
        children: [
          const LineIcon(chatIconPath),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(keepWords('과목 채팅방'), style: textTheme.bodyLarge),
                Text(keepWords(_countText(chat)), style: textTheme.bodyMedium),
              ],
            ),
          ),
          AppButton(
            label: chat.roomId == null ? '들어가기' : '대화 보기',
            neutral: true,
            compact: true,
            onPressed: () => _open(context, ref, chat),
          ),
        ],
      ),
    );
  }
}

String _countText(CourseChat chat) =>
    chat.memberCount == 0 ? '같은 분반 학생과 이야기해 보세요' : '같은 분반 ${chat.memberCount}명이 함께 있어요';

/// 들어가기 전에 무엇이 보이는지 알린다.
class _EnterSheet extends StatelessWidget {
  const _EnterSheet(this.chat);

  final CourseChat chat;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s8,
                children: [
                  Text(
                    keepWords('${chat.name} 채팅방에 들어갈까요?'),
                    style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21),
                  ),
                  Text(
                    keepWords('들어가면 이 방에 있는 학생에게 내 이름과 학과가 보여요. 같은 분반 학생만 들어올 수 있어요.'),
                    style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s16),
                  ),
                  const SizedBox(height: AppSpace.s4),
                  Row(
                    spacing: AppSpace.s12,
                    children: [
                      const LineIcon(chatIconPath, size: 32),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(keepWords(_countText(chat)), style: textTheme.bodyLarge),
                            Text('언제든 나갈 수 있어요', style: textTheme.bodyMedium),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s24),
          PrevNextRow(
            prev: AppButton(label: '닫기', neutral: true, onPressed: () => Navigator.pop(context)),
            next: AppButton(label: '들어가기', onPressed: () => Navigator.pop(context, true)),
          ),
        ],
      ),
    );
  }
}
