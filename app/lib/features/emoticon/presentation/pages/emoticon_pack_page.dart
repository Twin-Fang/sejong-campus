import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../domain/entities/emoticon.dart';
import '../../emoticon_providers.dart';
import '../providers/emoticon_data_providers.dart';
import '../widgets/emoticon_image.dart';

/// 묶음 하나. 그림을 모두 보고 받는다. 채팅에서 이모티콘을 누르면 여는 화면이다.
class EmoticonPackPage extends ConsumerWidget {
  const EmoticonPackPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) => BackScaffold(
    title: '이모티콘',
    body: switch (ref.watch(emoticonPackProvider(id))) {
      AsyncValue(value: final pack?) => _Pack(pack),
      AsyncValue(isLoading: true) => const SkeletonDetail(),
      AsyncValue(error: AppException(statusCode: 410)) => MessageView(
        scene: SolidScene.gone,
        title: '내려간 이모티콘이에요',
        message: '이미 받은 학생만 쓸 수 있어요.',
        actionLabel: '다른 이모티콘 보기',
        onAction: () => context.pushReplacement('/emoticons'),
      ),
      AsyncValue(error: AppException(statusCode: 400 || 404)) => const MessageView(
        scene: SolidScene.lost,
        message: '이모티콘을 찾지 못했어요.',
      ),
      AsyncValue(:final error?) => MessageView.error(error, onRetry: () => ref.invalidate(emoticonPackProvider(id))),
      _ => const SizedBox.shrink(),
    },
  );
}

class _Pack extends ConsumerStatefulWidget {
  const _Pack(this.pack);

  final EmoticonPack pack;

  @override
  ConsumerState<_Pack> createState() => _PackState();
}

class _PackState extends ConsumerState<_Pack> {
  bool _isBusy = false;

  Future<void> _receive() async {
    final id = widget.pack.id;
    setState(() => _isBusy = true);
    final done = await attempt(context, () => ref.read(emoticonRepositoryProvider).receive(id));
    if (!mounted) return;
    setState(() => _isBusy = false);
    if (!done) return;
    AppHaptics.success();
    showNotice(context, '이모티콘을 받았어요. 채팅에서 보낼 수 있어요.');
    ref.invalidate(emoticonPackProvider(id));
    refreshReceived(ref);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final pack = widget.pack;
    final note = pack.isDefault
        ? '받지 않아도 채팅에서 바로 쓸 수 있어요.'
        : !pack.isReceivable
        ? '내려간 이모티콘이에요. 이미 받아서 계속 쓸 수 있어요.'
        : null;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpace.s20),
            children: [
              Text(keepWords(pack.name), style: textTheme.headlineMedium),
              const SizedBox(height: AppSpace.s4),
              Text(keepWords(pack.maker), style: textTheme.bodyMedium),
              const SizedBox(height: AppSpace.s12),
              Text(keepWords(pack.summary), style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular)),
              const SizedBox(height: AppSpace.s20),
              Container(
                padding: const EdgeInsets.all(AppSpace.s12),
                decoration: BoxDecoration(
                  color: context.colors.bgNeutralWeak,
                  borderRadius: BorderRadius.circular(AppRadius.r4),
                ),
                child: LayoutBuilder(
                  builder: (_, box) => Wrap(
                    children: [
                      for (final it in pack.emoticons)
                        Padding(
                          padding: const EdgeInsets.all(AppSpace.s4),
                          child: EmoticonImage(it.url, size: box.maxWidth / 4 - AppSpace.s8 - .1, label: it.name),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
          child: note != null
              ? Text(keepWords(note), textAlign: TextAlign.center, style: textTheme.bodyMedium)
              : AppButton(
                  label: pack.isReceived ? '받았어요' : '받기',
                  onPressed: _isBusy || pack.isReceived ? null : _receive,
                ),
        ),
      ],
    );
  }
}
