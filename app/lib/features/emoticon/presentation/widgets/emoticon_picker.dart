import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../domain/entities/emoticon.dart';
import '../providers/emoticon_data_providers.dart';
import '../providers/recent_emoticons.dart';
import 'emoticon_image.dart';

const _clockPath = 'M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16M12 7.5V12l3 2';
const _closePath = 'M6 6l12 12M18 6L6 18';
const _height = 280.0;
const _tab = 48.0;

// 보통의 휴대폰에서 한 줄에 네 개가 놓인다
const _cellWidth = 112.0;
const _cellHeight = 67.0;
const _recent = 'recent';

/// 채팅 입력칸 아래에서 이모티콘을 고르는 곳. 처음에는 최근에 보낸 것을, 없으면 첫 묶음을 보인다.
class EmoticonPicker extends ConsumerStatefulWidget {
  const EmoticonPicker({super.key, required this.picked, required this.onPick});

  final Emoticon? picked;
  final ValueChanged<Emoticon> onPick;

  @override
  ConsumerState<EmoticonPicker> createState() => _EmoticonPickerState();
}

class _EmoticonPickerState extends ConsumerState<EmoticonPicker> {
  // 보낼 때마다 순서가 바뀌면 누르려던 자리가 달라지므로 열 때 한 번만 읽는다
  late final Future<List<String>> _recentIds = switch (ref.read(meProvider).value?.id) {
    final memberId? => readRecentEmoticons(memberId),
    null => Future.value(const []),
  };
  String? _chosen;

  @override
  Widget build(BuildContext context) => Container(
    height: _height,
    padding: const EdgeInsets.only(top: AppSpace.s8),
    child: FutureBuilder(
      future: _recentIds,
      builder: (context, recentIds) => switch (ref.watch(usableEmoticonsProvider)) {
        AsyncValue(value: final packs?, isReloading: false) when recentIds.hasData => _content(packs, recentIds.data!),
        AsyncValue(:final error?, isLoading: false) => Padding(
          padding: const EdgeInsets.all(AppSpace.s12),
          child: SectionFailed(
            '이모티콘을 불러오지 못했어요. ${errorMessageOf(error)}',
            onRetry: () => ref.invalidate(usableEmoticonsProvider),
          ),
        ),
        _ => const SizedBox.shrink(),
      },
    ),
  );

  Widget _content(List<EmoticonPack> packs, List<String> recentIds) {
    final all = {
      for (final pack in packs)
        for (final it in pack.emoticons) it.id: it,
    };
    // 최근 목록에 있어도 지금은 쓸 수 없는 것은 뺀다
    final recent = [for (final id in recentIds) ?all[id]];
    final chosen = _chosen ?? (recent.isEmpty && packs.isNotEmpty ? packs.first.id : _recent);
    final shown = chosen == _recent ? recent : packs.where((it) => it.id == chosen).firstOrNull?.emoticons ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: _tab,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(left: AppSpace.s8),
                  children: [
                    _Tab(
                      label: '최근에 보낸 이모티콘',
                      isSelected: chosen == _recent,
                      onTap: () => setState(() => _chosen = _recent),
                      child: LineIcon(_clockPath, color: context.colors.fgMuted),
                    ),
                    for (final pack in packs)
                      _Tab(
                        label: pack.name,
                        isSelected: chosen == pack.id,
                        onTap: () => setState(() => _chosen = pack.id),
                        child: EmoticonImage(pack.emoticons.firstOrNull?.url, size: 32),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
              child: AppLinkButton(
                label: '이모티콘 받기',
                arrow: true,
                onPressed: () async {
                  await context.push('/emoticons');
                  // 받고 돌아오면 바로 고를 수 있게 한다
                  if (mounted) ref.invalidate(usableEmoticonsProvider);
                },
              ),
            ),
          ],
        ),
        Expanded(
          child: shown.isEmpty
              ? Center(child: Text('이모티콘을 보내면 여기에 모여요', style: Theme.of(context).textTheme.bodyMedium))
              : GridView(
                  key: ValueKey(chosen),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: _cellWidth,
                    mainAxisExtent: _cellHeight,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
                  children: [
                    for (final it in shown)
                      _Cell(emoticon: it, isPicked: widget.picked?.id == it.id, onTap: () => widget.onPick(it)),
                  ],
                ),
        ),
      ],
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.label, required this.isSelected, required this.onTap, required this.child});

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: isSelected,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: Material(
      color: isSelected ? context.colors.bgNeutralWeak : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.r3),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox.square(
          dimension: _tab,
          child: Center(child: child),
        ),
      ),
    ),
  );
}

class _Cell extends StatelessWidget {
  const _Cell({required this.emoticon, required this.isPicked, required this.onTap});

  final Emoticon emoticon;
  final bool isPicked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    void tap() {
      AppHaptics.select();
      onTap();
    }

    return Semantics(
      button: true,
      selected: isPicked,
      label: emoticon.name,
      hint: isPicked ? '한 번 더 누르면 보내요' : null,
      excludeSemantics: true,
      onTap: tap,
      child: Material(
        color: isPicked ? context.colors.bgNeutralWeak : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.r3),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: tap,
          child: Center(child: EmoticonImage(emoticon.url, size: 56)),
        ),
      ),
    );
  }
}

/// 보내기 전에 크게 보인다. 그림을 누르면 보낸다.
class EmoticonPreview extends StatelessWidget {
  const EmoticonPreview({super.key, required this.emoticon, required this.onSend, required this.onClose});

  final Emoticon emoticon;
  final VoidCallback onSend;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      // 닫기가 그림이 아니라 화면의 오른쪽 끝에 놓이게 폭을 채운다
      const SizedBox(width: double.infinity),
      Semantics(
        button: true,
        label: '${emoticon.name} 이모티콘 보내기',
        excludeSemantics: true,
        onTap: onSend,
        child: GestureDetector(
          onTap: onSend,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
            child: EmoticonImage(emoticon.url, size: 120),
          ),
        ),
      ),
      Positioned(
        top: 0,
        right: 0,
        child: IconButton(
          tooltip: '이모티콘 그만 고르기',
          onPressed: onClose,
          icon: LineIcon(_closePath, size: 20, color: context.colors.fgMuted),
        ),
      ),
    ],
  );
}
