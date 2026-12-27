import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../domain/entities/public_profile.dart';
import '../providers/me_provider.dart';
import '../widgets/avatar_image.dart';
import '../widgets/profile_report.dart';
import '../widgets/profile_sections.dart';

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
      body = _content(profile, canReport: me != null && me.id != memberId);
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
      body = const ProfileSkeleton();
    }
    return BackScaffold(title: '프로필', body: body);
  }

  Widget _content(PublicProfile profile, {required bool canReport}) => ListView(
    padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
    children: [
      ProfileTop(
        avatar: AvatarImage(profile.avatar, size: AppSize.avatarLarge),
        name: profile.name,
        about: [if (profile.admissionYear.isNotEmpty) '${profile.admissionYear}학번', ?profile.major].join(' · '),
        headline: profile.introduction.headline,
      ),
      ProfileDetails(introduction: profile.introduction, interests: profile.interests),
      if (canReport) ...[const SizedBox(height: AppSpace.s24), ProfileReport(memberId: memberId)],
    ],
  );
}

/// 프로필을 불러오는 동안의 자리.
class ProfileSkeleton extends StatelessWidget {
  const ProfileSkeleton({super.key});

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
