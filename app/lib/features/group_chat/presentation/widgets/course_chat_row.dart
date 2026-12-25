import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_svg.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../../chat/presentation/pages/chat_list_page.dart' show chatIconPath;
import '../../../chat/presentation/providers/chat_rooms_provider.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../menu/domain/entities/app_feature.dart';
import '../../domain/entities/group_chat.dart';
import '../../group_chat_providers.dart';

/// 과목 화면의 과목 채팅방 한 줄. 이번 학기에 듣는 과목이 아니면 보이지 않는다.
class CourseChatRow extends ConsumerWidget {
  const CourseChatRow({super.key, required this.courseNumber, required this.section});

  final String courseNumber;
  final String section;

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
            onPressed: () => openCourseChat(context, ref, chat),
          ),
        ],
      ),
    );
  }
}

/// 과목 채팅방을 연다. 처음이면 무엇이 보이는지 알리고 들어간다.
Future<void> openCourseChat(BuildContext context, WidgetRef ref, CourseChat chat) async {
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
  // 돌아왔을 때 들어간 방이 목록에 있어야 한다
  ref.invalidate(chatRoomsProvider);
  await context.push('/chat/$roomId');
}

/// 채팅 목록 아래의, 아직 들어가지 않은 이번 학기 과목의 채팅방.
class JoinableCourses extends ConsumerWidget {
  const JoinableCourses(this.courses, {super.key});

  final AsyncValue<List<CourseChat>> courses;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final chats = courses.value;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text('들어갈 수 있는 과목', style: textTheme.titleLarge)),
          if (chats == null)
            SectionFailed(
              '과목 채팅방을 불러오지 못했어요. ${errorMessageOf(courses.error!)}',
              onRetry: () => ref.invalidate(courseChatsProvider),
            )
          else
            for (final chat in chats.where((it) => it.roomId == null))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
                child: Row(
                  spacing: AppSpace.s14,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: context.colors.bgNeutralWeak,
                        borderRadius: BorderRadius.circular(48 * AppSize.avatarRadius),
                      ),
                      child: AppSvg(AppFeature.courses.icon, height: 24, color: context.colors.fgMuted),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(keepWords(chat.name), style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
                          Text(
                            keepWords(
                              '${chat.section}분반 · ${chat.memberCount == 0 ? '첫 이야기를 해 보세요' : '${chat.memberCount}명이 함께 있어요'}',
                            ),
                            style: textTheme.labelSmall?.copyWith(color: context.colors.fgMuted),
                          ),
                        ],
                      ),
                    ),
                    AppButton(
                      label: '들어가기',
                      neutral: true,
                      compact: true,
                      onPressed: () => openCourseChat(context, ref, chat),
                    ),
                  ],
                ),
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
