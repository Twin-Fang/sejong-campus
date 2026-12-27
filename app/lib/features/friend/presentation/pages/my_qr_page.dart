import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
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

/// 내 QR. 10분이 지나면 새 QR로 바뀐다.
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
    if (code.value case final code? when !code.expiresAt.isAfter(DateTime.now())) ref.invalidate(myCodeProvider);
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
    final left = code?.expiresAt.difference(DateTime.now()).inMinutes ?? 0;
    return BackScaffold(
      title: '내 QR',
      body: AuthLayout(
        footer: [
          AppButton(label: '친구 QR 찍기', neutral: true, onPressed: () => context.pushReplacement('/friends/scan')),
        ],
        children: [
          const SizedBox(height: AppSpace.s24),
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
          const SizedBox(height: AppSpace.s24),
          Text(keepWords('친구가 이 QR을 찍고 확인하면\n바로 친구가 돼요.'), textAlign: TextAlign.center, style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}
