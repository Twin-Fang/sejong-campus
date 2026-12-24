import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../domain/entities/public_profile.dart';
import '../providers/me_provider.dart';
import '../widgets/avatar_image.dart';
import '../widgets/profile_report.dart';

/// 다른 학생에게 공개한 프로필.
class PublicProfilePage extends ConsumerWidget {
  const PublicProfilePage({super.key, required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(publicProfileProvider(memberId));
    final profile = async.isReloading ? null : async.value;
    final Widget body;
    if (profile != null) {
      final me = ref.watch(meProvider).value;
      // 내 프로필에는 신고를 두지 않는다
      body = _content(context, profile, canReport: me != null && me.id != memberId);
    } else if (async.hasError && !async.isLoading) {
      final error = async.error!;
      // 주소가 회원 번호 모양이 아니면 400이다
      final missing = error is AppException && (error.statusCode == 404 || error.statusCode == 400);
      body = missing
          ? MessageView(
              scene: SolidScene.lost,
              title: '프로필을 찾지 못했어요',
              message: '공개하지 않았거나 없는 프로필이에요.',
              actionLabel: '홈으로 가기',
              onAction: () => context.go('/'),
            )
          : MessageView.error(
              error,
              title: '프로필을 불러오지 못했어요',
              onRetry: () => ref.invalidate(publicProfileProvider(memberId)),
            );
    } else {
      body = const _Waiting();
    }
    return BackScaffold(title: '프로필', body: body);
  }

  Widget _content(BuildContext context, PublicProfile profile, {required bool canReport}) {
    final textTheme = Theme.of(context).textTheme;
    final introduction = profile.introduction;
    Widget text(String value, TextStyle? style, {TextAlign align = TextAlign.center}) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
      child: Text(keepWords(value), textAlign: align, style: style),
    );
    Widget heading(String value) => Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s24, AppSpace.s20, AppSpace.s4),
      child: Semantics(header: true, child: Text(value, style: textTheme.bodyMedium)),
    );
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
      children: [
        Center(child: AvatarImage(profile.avatar, size: AppSize.avatarLarge)),
        const SizedBox(height: AppSpace.s16),
        text(profile.name, textTheme.headlineMedium),
        text([if (profile.admissionYear.isNotEmpty) '${profile.admissionYear}학번', ?profile.major].join(' · '), textTheme.bodyMedium),
        if (introduction.headline.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s12),
          text(introduction.headline, textTheme.titleLarge),
        ],
        if (introduction.links.isNotEmpty) heading('링크'),
        for (final MapEntry(key: link, value: url) in introduction.links.entries)
          AppRow(
            label: link.label,
            onTap: () async {
              if (!await openWebLink(url) && context.mounted) showErrorNotice(context, '페이지를 열지 못했어요');
            },
          ),
        if (introduction.about.isNotEmpty) ...[
          heading('자기소개'),
          text(introduction.about, textTheme.bodyLarge, align: TextAlign.start),
        ],
        if (profile.interests.isNotEmpty) ...[
          heading('관심 분야'),
          text(profile.interests.join(' · '), textTheme.bodyLarge, align: TextAlign.start),
        ],
        if (canReport) ...[const SizedBox(height: AppSpace.s24), ProfileReport(memberId: memberId)],
      ],
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => const SkeletonPage(
    padding: EdgeInsets.all(AppSpace.s16),
    children: [
      Center(
        child: Skeleton(
          width: AppSize.avatarLarge,
          height: AppSize.avatarLarge,
          radius: AppSize.avatarLarge * AppSize.avatarRadius,
        ),
      ),
      SizedBox(height: AppSpace.s20),
      Center(child: Skeleton(width: 120, height: 26)),
      SizedBox(height: AppSpace.s10),
      Center(child: Skeleton(width: 180)),
      SizedBox(height: AppSpace.s20),
      Center(child: Skeleton(width: 240, height: 20)),
      SizedBox(height: AppSpace.s32),
      SkeletonLine(.2),
      SizedBox(height: AppSpace.s12),
      Skeleton(),
      SizedBox(height: AppSpace.s10),
      SkeletonLine(.7, height: 16),
    ],
  );
}
