import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../auth_providers.dart';
import '../../domain/entities/avatar.dart';
import '../ask_login.dart';
import '../providers/me_provider.dart';
import 'avatar_image.dart';

const _columns = 4;

/// 캐릭터 고르는 창을 연다. 로그인 전이면 로그인 안내를 먼저 띄운다.
void openAvatarSheet(BuildContext context, {required bool loggedIn}) {
  void open() => showAppBottomSheet<void>(context, builder: (_) => const _AvatarSheet());
  if (loggedIn) {
    open();
    return;
  }
  askLogin(
    context,
    title: '로그인하고 캐릭터를 골라 보세요',
    message: '고른 캐릭터가 내 프로필에 보여요.',
    onLoggedIn: () {
      if (context.mounted) open();
    },
  );
}

/// 누르면 바로 저장하고 닫는다.
class _AvatarSheet extends ConsumerStatefulWidget {
  const _AvatarSheet();

  @override
  ConsumerState<_AvatarSheet> createState() => _AvatarSheetState();
}

class _AvatarSheetState extends ConsumerState<_AvatarSheet> {
  Avatar? _saving;
  String? _error;

  Future<void> _pick(Avatar avatar) async {
    if (_saving != null) return;
    AppHaptics.select();
    setState(() {
      _saving = avatar;
      _error = null;
    });
    // 저장하는 사이에 창을 닫아도 새 값을 받게 먼저 잡아 둔다
    final container = ProviderScope.containerOf(context);
    try {
      await ref.read(authRepositoryProvider).saveAvatar(avatar);
    } catch (error) {
      AppHaptics.error();
      if (!mounted) return;
      setState(() {
        _saving = null;
        _error = errorMessageOf(error);
      });
      return;
    }
    container.invalidate(meProvider);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final selected = _saving ?? ref.watch(meProvider).value?.avatar;
    final error = _error;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s16,
        children: [
          Semantics(header: true, child: Text('어떤 캐릭터로 할까요?', style: textTheme.titleLarge)),
          LayoutBuilder(
            builder: (context, constraints) {
              final size = (constraints.maxWidth - AppSpace.s12 * (_columns - 1)) / _columns;
              return Wrap(
                spacing: AppSpace.s12,
                runSpacing: AppSpace.s12,
                children: [
                  for (final avatar in Avatar.values) _choice(avatar, avatar == selected, size.floorToDouble()),
                ],
              );
            },
          ),
          if (error != null)
            Semantics(
              liveRegion: true,
              child: Text(error, style: textTheme.bodyLarge?.copyWith(color: colors.fgBrand)),
            ),
        ],
      ),
    );
  }

  Widget _choice(Avatar avatar, bool selected, double size) {
    return Semantics(
      button: true,
      selected: selected,
      label: avatar.label,
      child: PressScale(
        child: GestureDetector(
          onTap: () => _pick(avatar),
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.fast),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(size * AppSize.avatarRadius),
              border: Border.all(
                color: selected ? context.colors.fgBrand : Colors.transparent,
                width: AppSize.selectedStroke,
              ),
            ),
            child: AvatarImage(avatar, size: size),
          ),
        ),
      ),
    );
  }
}
