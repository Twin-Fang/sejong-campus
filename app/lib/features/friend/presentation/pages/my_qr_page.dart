import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/links/share_text.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/qr_code.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../friend_providers.dart';

const _tick = Duration(seconds: 5);
// 링크를 받은 친구가 누를 시간이 남게, 코드의 남은 시간이 이보다 적으면 새로 받는다
const _minLeft = Duration(minutes: 5);

/// 내 QR. 코드는 10분 동안 쓸 수 있고, 5분이 지나면 새 QR로 바뀐다.
class MyQrPage extends ConsumerStatefulWidget {
  const MyQrPage({super.key});

  @override
  ConsumerState<MyQrPage> createState() => _MyQrPageState();
}

class _MyQrPageState extends ConsumerState<MyQrPage> {
  late final _timer = Timer.periodic(_tick, (_) => _onTick());

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _onTick() {
    final code = ref.read(myCodeProvider);
    if (code.isLoading) return;
    final renewAt = code.value?.expiresAt.subtract(_minLeft);
    if (renewAt != null && !renewAt.isAfter(DateTime.now())) ref.invalidate(myCodeProvider);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final me = currentOf(ref.watch(meProvider));
    final async = ref.watch(myCodeProvider);
    final code = currentOf(async);
    if (async.hasError && !async.isLoading) {
      return BackScaffold(
        title: '내 QR',
        body: MessageView.error(async.error!, title: 'QR을 만들지 못했어요', onRetry: () => ref.invalidate(myCodeProvider)),
      );
    }
    final left = code?.expiresAt.difference(DateTime.now().add(_minLeft)).inMinutes ?? 0;
    return BackScaffold(
      title: '내 QR',
      body: AuthLayout(
        footer: [
          AppButton(
            label: '다른 앱으로 공유하기',
            onPressed: code == null ? null : () => shareText('세종캠퍼스 친구 추가 링크예요. 5분 안에 눌러 주세요.\n${webUrl(code.path)}'),
          ),
          AppButton(label: '친구 QR 찍기', neutral: true, onPressed: () => context.pushReplacement('/friends/scan')),
        ],
        children: [
          const SizedBox(height: AppSpace.s8),
          Center(
            child: Container(
              padding: const EdgeInsets.all(AppSpace.s24),
              decoration: BoxDecoration(
                border: Border.all(color: colors.strokeWeak),
                borderRadius: BorderRadius.circular(AppRadius.r6),
              ),
              child: Column(
                spacing: AppSpace.s8,
                children: [
                  AvatarImage(me?.avatar ?? Avatar.gate, size: AppSize.avatarRow),
                  Text(me?.name ?? '', style: textTheme.titleLarge),
                  const SizedBox(height: AppSpace.s4),
                  code == null
                      ? const Skeleton(width: 220, height: 220)
                      : QrCode(webUrl(code.path), label: '내 친구 추가 QR'),
                  const SizedBox(height: AppSpace.s4),
                  Text(
                    keepWords(left > 0 ? '$left분 뒤 새 QR로 바뀌어요' : '곧 새 QR로 바뀌어요'),
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s8),
          Text(keepWords('친구가 확인하면 바로 친구가 돼요.'), textAlign: TextAlign.center, style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}
