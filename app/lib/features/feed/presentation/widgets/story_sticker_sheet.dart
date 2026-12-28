import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../domain/entities/story_sticker.dart';
import '../feed_tone.dart';
import '../story_stickers.dart';

/// 고른 스티커.
sealed class StickerPick {
  const StickerPick();
}

enum StickerKind { photo, frame, time, date }

class KindPick extends StickerPick {
  const KindPick(this.kind);

  final StickerKind kind;
}

/// 눌러서 답하는 스티커.
class AskPick extends StickerPick {
  const AskPick(this.type);

  final StickerType type;
}

class CharacterPick extends StickerPick {
  const CharacterPick(this.avatar);

  final Avatar avatar;
}

class EmojiPick extends StickerPick {
  const EmojiPick(this.value);

  final String value;
}

const _asks = [
  (StickerType.mention, '언급', FeedGlyph.at, Color(0xFFFF6A00)),
  (StickerType.link, '링크', FeedGlyph.link, Color(0xFF029AF7)),
  (StickerType.question, '질문', FeedGlyph.ask, Color(0xFFB400C1)),
  (StickerType.poll, '설문', FeedGlyph.bars, Color(0xFFE40068)),
];

const _pills = [
  (StickerKind.photo, '사진', FeedGlyph.picture, Color(0xFF1FB141)),
  (StickerKind.frame, '프레임', FeedGlyph.frame, Color(0xFFFF8503)),
  (StickerKind.time, '시각', FeedGlyph.clock, Color(0xFF7B3FF2)),
  (StickerKind.date, '날짜', FeedGlyph.day, Color(0xFFE40068)),
];

// 웹과 순서가 같다
const _characters = [Avatar.s, Avatar.e, Avatar.j, Avatar.o, Avatar.n, Avatar.g, Avatar.gate];

const _emojis =
    '😀 😂 🥹 😍 😘 😎 🤩 🥳 😴 😭 😡 😱 🤔 🫠 🤗 🙏 👍 👏 🙌 💪 🤞 ✌️ 👀 💯 ❤️ 💔 💕 ✨ ⭐ 🔥 🎉 🎂 🎓 📚 ✏️ 💻 ☕ 🍜 🍗 🍺 ⚽ 🎧 🎮 🌸 🌧️ ❄️ 🌙 🐶';

/// 아래에서 올라오는 스티커 판. 화면의 위에서 [top]만큼 떨어진다. 고르지 않고 닫으면 null이다.
/// [hasMention]이 false면 언급을 뺀다. 단체의 스토리에서는 학생을 언급할 수 없다.
Future<StickerPick?> showStickerSheet(BuildContext context, {required double top, required bool hasMention}) =>
    showModalBottomSheet<StickerPick>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      barrierColor: Colors.transparent,
      barrierLabel: '스티커 닫기',
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => _StickerSheet(top: top, hasMention: hasMention),
    );

class _StickerSheet extends StatelessWidget {
  const _StickerSheet({required this.top, required this.hasMention});

  final double top;
  final bool hasMention;

  @override
  Widget build(BuildContext context) {
    void pick(StickerPick pick) {
      AppHaptics.select();
      Navigator.pop(context, pick);
    }

    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height - top,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: ColoredBox(
            color: const Color(0xB82A2826),
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 5,
                  margin: const EdgeInsets.only(top: 9.5, bottom: 10.5),
                  decoration: BoxDecoration(
                    color: AppColors.onSolid.withValues(alpha: .75),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(12, 8, 12, 20 + bottom),
                    children: [
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 14,
                        runSpacing: 13,
                        children: [
                          for (final (type, name, icon, color) in _asks)
                            if (hasMention || type != StickerType.mention)
                              _pill(name, icon, color, onTap: () => pick(AskPick(type))),
                          _emojiPill('공감', onTap: () => pick(const AskPick(StickerType.reaction))),
                          _emojiPill('이모지 막대', hasTrack: true, onTap: () => pick(const AskPick(StickerType.slider))),
                          for (final (kind, name, icon, color) in _pills)
                            _pill(name, icon, color, onTap: () => pick(KindPick(kind))),
                        ],
                      ),
                      const SizedBox(height: 22),
                      _title('캐릭터'),
                      _grid(4, 88, [
                        for (final avatar in _characters)
                          (
                            '캐릭터 ${avatar.label}',
                            Image.asset(CharacterLook.asset(avatar), width: 74, height: 74),
                            () => pick(CharacterPick(avatar)),
                          ),
                      ], gap: 8),
                      const SizedBox(height: 18),
                      _title('이모지'),
                      _emojiGrid((emoji) => pick(EmojiPick(emoji))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill(String name, String icon, Color color, {required VoidCallback onTap}) => Semantics(
    button: true,
    child: Material(
      color: AppColors.onSolid,
      borderRadius: BorderRadius.circular(9),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 37),
          padding: const EdgeInsets.fromLTRB(9, 6, 10, 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              LineIcon(icon, size: 20, color: color),
              Text(name, style: FeedText.s16.medium.copyWith(fontSize: 15, height: 20 / 15)),
            ],
          ),
        ),
      ),
    ),
  );

  /// 이모지로 보이는 공감과 이모지 막대.
  Widget _emojiPill(String label, {required VoidCallback onTap, bool hasTrack = false}) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        width: hasTrack ? null : 37,
        height: 37,
        padding: EdgeInsets.symmetric(horizontal: hasTrack ? 9 : 0),
        decoration: BoxDecoration(color: AppColors.onSolid, borderRadius: BorderRadius.circular(hasTrack ? 9 : 19)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 2,
          children: [
            const Text('😍', textScaler: TextScaler.noScaling, style: TextStyle(fontSize: 19, height: 1.1)),
            if (hasTrack)
              Container(
                width: 30,
                height: 6,
                decoration: BoxDecoration(color: FeedTone.line, borderRadius: BorderRadius.circular(3)),
              ),
          ],
        ),
      ),
    ),
  );

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
    child: Semantics(
      header: true,
      child: Text(text, style: FeedText.s14.strong.tint(AppColors.onSolid.withValues(alpha: .7))),
    ),
  );
}

Widget _grid(int columns, double height, List<(String, Widget, VoidCallback)> cells, {double gap = 0}) =>
    GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisExtent: height,
        mainAxisSpacing: gap,
        crossAxisSpacing: gap,
      ),
      itemCount: cells.length,
      itemBuilder: (_, index) {
        final (label, child, onTap) = cells[index];
        return Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          onTap: onTap,
          child: InkResponse(
            onTap: onTap,
            radius: height / 2,
            child: Center(child: child),
          ),
        );
      },
    );

Widget _emojiGrid(ValueChanged<String> onPick) => _grid(6, 56, [
  for (final emoji in _emojis.split(' '))
    (
      emoji,
      Text(emoji, textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 36, height: 1.2)),
      () => onPick(emoji),
    ),
]);

/// 이모지 하나를 고르는 판. 고르지 않고 닫으면 null이다.
Future<String?> showEmojiSheet(BuildContext context) => showModalBottomSheet<String>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  showDragHandle: true,
  barrierColor: Colors.transparent,
  barrierLabel: '이모지 닫기',
  backgroundColor: const Color(0xF02A2826),
  builder: (context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .5,
    child: ListView(
      padding: EdgeInsets.fromLTRB(12, 0, 12, 20 + MediaQuery.viewPaddingOf(context).bottom),
      children: [
        _emojiGrid((emoji) {
          AppHaptics.select();
          Navigator.pop(context, emoji);
        }),
      ],
    ),
  ),
);
