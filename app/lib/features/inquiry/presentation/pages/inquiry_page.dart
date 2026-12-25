import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/image_viewer.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../../core/widgets/state_label.dart';
import '../../../notifications/presentation/providers/notifications_provider.dart';
import '../../../notifications/presentation/widgets/notification_tile.dart';
import '../../domain/entities/inquiry.dart';
import '../providers/inquiry_data_providers.dart';
import '../widgets/inquiry_photo_field.dart';

/// 보낸 문의 하나. 답변 알림을 누르면 이 화면이 열린다.
class InquiryPage extends ConsumerWidget {
  const InquiryPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 답변을 열면 서버가 그 알림을 읽은 것으로 한다
    ref.listen(inquiryProvider(id), (_, next) {
      if (next.value?.answer != null && !next.isLoading) {
        ref
          ..invalidate(notificationsProvider)
          ..invalidate(unreadCountProvider);
      }
    });
    return BackScaffold(
      title: '내 문의',
      body: switch (ref.watch(inquiryProvider(id))) {
        AsyncValue(value: final inquiry?, isReloading: false) => _Detail(inquiry),
        AsyncValue(isLoading: true) => const SkeletonDetail(),
        // 주소의 id가 틀리면 400, 없거나 내 것이 아니면 404다
        AsyncValue(error: AppException(statusCode: 400 || 404)) => const MessageView(
          scene: SolidScene.lost,
          message: '문의를 찾지 못했어요.',
        ),
        AsyncValue(:final error?) => MessageView.error(
          error,
          title: '문의를 불러오지 못했어요',
          onRetry: () => ref.invalidate(inquiryProvider(id)),
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.inquiry);

  final Inquiry inquiry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final body = textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular);
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s32),
      children: [
        StateLabel(inquiry.stateLabel, active: inquiry.answer != null),
        const SizedBox(height: AppSpace.s4),
        Text('${inquiry.type.label} · ${receivedText(inquiry.createdAt)}', style: textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s16),
        SelectableText(inquiry.content, style: body),
        if (inquiry.images.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s16),
          Wrap(
            spacing: AppSpace.s10,
            runSpacing: AppSpace.s10,
            children: [for (final image in inquiry.images) _Photo(inquiryId: inquiry.id, image: image)],
          ),
        ],
        const SizedBox(height: AppSpace.s24),
        if (inquiry.answer case final answer?)
          Container(
            padding: const EdgeInsets.all(AppSpace.s20),
            decoration: BoxDecoration(color: colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r4)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s8,
              children: [
                Text('답변', style: textTheme.labelLarge),
                SelectableText(answer, style: body),
                Text(receivedText(inquiry.answeredAt!), style: textTheme.labelSmall?.copyWith(color: colors.fgMuted)),
              ],
            ),
          ),
        if (inquiry.done)
          Center(
            child: AppLinkButton(label: '새로 문의하기', onPressed: () => context.push('/me/inquiries/new')),
          )
        else ...[
          const Divider(),
          const SizedBox(height: AppSpace.s20),
          Text('답변이 오면 알림으로 알려 드려요.', style: textTheme.bodyMedium),
        ],
      ],
    );
  }
}

/// 붙인 사진. 받는 동안이나 받지 못했을 때는 빈 칸이고, 누르면 크게 보인다.
class _Photo extends ConsumerWidget {
  const _Photo({required this.inquiryId, required this.image});

  final String inquiryId;
  final InquiryImage image;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(inquiryImageProvider((inquiryId: inquiryId, imageId: image.id))).value;
    return Semantics(
      button: bytes != null,
      label: image.name,
      child: GestureDetector(
        onTap: bytes == null
            ? null
            : () => showImageViewer(context, (name: image.name, contentType: image.contentType, bytes: bytes)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.r3),
          child: Container(
            width: inquiryPhotoSize,
            height: inquiryPhotoSize,
            color: context.colors.bgNeutralWeak,
            child: bytes == null
                ? null
                : Image.memory(
                    bytes,
                    fit: BoxFit.cover,
                    cacheWidth: (inquiryPhotoSize * MediaQuery.devicePixelRatioOf(context)).round(),
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
          ),
        ),
      ),
    );
  }
}
