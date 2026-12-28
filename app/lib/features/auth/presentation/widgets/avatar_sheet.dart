import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_size.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../feed/presentation/photo_tools.dart';
import '../../domain/entities/avatar.dart';
import '../../domain/entities/me.dart';
import '../../domain/repositories/auth_repository.dart';
import '../ask_login.dart';
import '../pages/photo_crop_page.dart';
import '../providers/me_provider.dart';
import 'avatar_image.dart';

const _columns = 4;

/// 올리는 사진의 한 변.
const _photoSide = 512;

/// 프로필 사진을 올리거나 캐릭터를 고르는 창을 연다. 로그인 전이면 로그인 안내를 먼저 띄운다.
void openAvatarSheet(BuildContext context, {required bool loggedIn}) {
  void open() => showAppBottomSheet<void>(context, builder: (_) => const _AvatarSheet());
  if (loggedIn) {
    open();
    return;
  }
  askLogin(
    context,
    title: '로그인하고 프로필을 꾸며 보세요',
    message: '올린 사진이나 고른 캐릭터가 내 프로필에 보여요.',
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
  bool _busy = false;

  Future<void> _pick(Avatar avatar) async {
    if (_busy) return;
    AppHaptics.select();
    setState(() => _saving = avatar);
    await _save((repository) => repository.saveAvatar(avatar));
  }

  Future<void> _upload() async {
    if (_busy) return;
    final picked = (await pickPhotoDrafts(context, max: 1)).firstOrNull;
    if (picked == null || !mounted) return;
    final photo = await cropProfilePhoto(context, picked);
    if (photo == null || !mounted) return;
    await _save((repository) async => repository.savePhoto(await renderPhoto(photo, 1, maxSide: _photoSide)));
  }

  Future<void> _save(Future<Me> Function(AuthRepository repository) change) async {
    setState(() => _busy = true);
    try {
      await ref.read(meProvider.notifier).save(change);
    } catch (error) {
      AppHaptics.error();
      if (!mounted) return;
      showErrorNotice(context, errorMessageOf(error));
      setState(() {
        _saving = null;
        _busy = false;
      });
      return;
    }
    // 저장하는 사이에 창을 닫았으면 아래 화면을 닫지 않는다
    if (mounted && ModalRoute.of(context)!.isCurrent) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final face = ref.watch(meProvider).value?.avatar;
    final selected = _saving ?? face?.character;
    final hasPhoto = face?.photo != null;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s16,
        children: [
          Semantics(header: true, child: Text('프로필 사진', style: textTheme.titleLarge)),
          Row(
            spacing: AppSpace.s8,
            children: [
              Expanded(
                child: AppButton(
                  label: hasPhoto ? '사진 바꾸기' : '사진 올리기',
                  neutral: true,
                  onPressed: _busy ? null : _upload,
                ),
              ),
              if (hasPhoto)
                Expanded(
                  child: AppButton(
                    label: '사진 지우기',
                    neutral: true,
                    onPressed: _busy ? null : () => _save((repository) => repository.deletePhoto()),
                  ),
                ),
            ],
          ),
          Semantics(header: true, child: Text('캐릭터', style: textTheme.titleLarge)),
          if (hasPhoto) Text('사진을 지우면 고른 캐릭터가 보여요.', style: textTheme.bodyMedium),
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
            child: AvatarImage((character: avatar, photo: null), size: size),
          ),
        ),
      ),
    );
  }
}
