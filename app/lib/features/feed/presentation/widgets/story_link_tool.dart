import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/line_icon.dart';
import '../feed_tone.dart';
import '../story_ask.dart';
import 'story_ask_tool.dart';
import 'story_tool_parts.dart';

const _maxUrl = 500, _maxText = 100;

/// 링크의 주소와 스티커에 보일 글을 적는다.
class StoryLinkTool extends StatefulWidget {
  const StoryLinkTool({
    super.key,
    required this.look,
    required this.onChanged,
    required this.onClose,
    required this.onDone,
  });

  final AskLook look;
  final ValueChanged<AskLook> onChanged;
  final VoidCallback onClose;
  final VoidCallback onDone;

  @override
  State<StoryLinkTool> createState() => _StoryLinkToolState();
}

class _StoryLinkToolState extends State<StoryLinkTool> {
  late final _url = TextEditingController(text: widget.look.url);
  late final _text = TextEditingController(text: widget.look.text);
  late bool _isNaming = widget.look.text.isNotEmpty;
  bool _hasTried = false;

  String? get _link => toLink(_url.text);

  @override
  void dispose() {
    _url.dispose();
    _text.dispose();
    super.dispose();
  }

  void _submit() => _link == null ? setState(() => _hasTried = true) : widget.onDone();

  @override
  Widget build(BuildContext context) {
    final link = _link, isWrong = _hasTried && link == null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: ColoredBox(
          color: const Color(0xDB1C1B1A),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: storyMaxTextScale,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 35, 16, 16),
              children: [
                Row(
                  children: [
                    _round('닫기', FeedGlyph.close, const Color(0x24FFFFFF), widget.onClose),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          '링크 추가',
                          textAlign: TextAlign.center,
                          style: FeedText.s14
                              .copyWith(fontSize: 15, fontWeight: FontWeight.w700)
                              .tint(AppColors.onSolid),
                        ),
                      ),
                    ),
                    _round('완료', FeedGlyph.check, link == null ? const Color(0x24FFFFFF) : FeedTone.go, _submit),
                  ],
                ),
                const SizedBox(height: 16),
                _field(
                  '주소',
                  _url,
                  hint: 'https://example.com',
                  max: _maxUrl,
                  keyboard: TextInputType.url,
                  onChanged: (url) => widget.onChanged(widget.look.copyWith(url: url)),
                ),
                const SizedBox(height: 6),
                Semantics(
                  liveRegion: isWrong,
                  child: Text(
                    isWrong ? 'https://로 시작하는 주소를 적어 주세요.' : '스토리를 보는 사람이 스티커를 누르면 이 주소로 갈 수 있어요.',
                    style: isWrong
                        ? FeedText.s12.strong.tint(const Color(0xFFFFB3BA))
                        : FeedText.s12.tint(AppColors.onSolid.withValues(alpha: .75)),
                  ),
                ),
                const SizedBox(height: 24),
                if (_isNaming)
                  _field(
                    '스티커에 보일 글',
                    _text,
                    hint: '예: 신청하러 가기',
                    max: _maxText,
                    onChanged: (text) => widget.onChanged(widget.look.copyWith(text: text)),
                  )
                else
                  Semantics(
                    button: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _isNaming = true),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Row(
                          spacing: 18,
                          children: [
                            const LineIcon(FeedGlyph.plus, size: 20, color: AppColors.onSolid),
                            Flexible(child: Text('스티커에 보일 글 바꾸기', style: FeedText.s14.tint(AppColors.onSolid))),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (link != null) ...[
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 12,
                    children: [
                      Flexible(
                        child: FittedBox(child: AskPicture(widget.look.copyWith(url: link))),
                      ),
                      StoryRestyle(widget.look, onChanged: widget.onChanged),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _round(String label, String icon, Color color, VoidCallback onTap) => IconButton(
    tooltip: label,
    onPressed: onTap,
    style: IconButton.styleFrom(
      fixedSize: const Size.square(44),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      backgroundColor: color,
    ),
    icon: LineIcon(icon, size: 20, color: AppColors.onSolid),
  );

  Widget _field(
    String label,
    TextEditingController controller, {
    required String hint,
    required int max,
    required ValueChanged<String> onChanged,
    TextInputType? keyboard,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      ExcludeSemantics(child: Text(label, style: FeedText.s14.copyWith(fontSize: 13).tint(AppColors.onSolid))),
      Semantics(
        label: label,
        child: TextField(
          controller: controller,
          autofocus: controller.text.isEmpty,
          keyboardType: keyboard,
          textInputAction: TextInputAction.done,
          inputFormatters: [LengthLimitingTextInputFormatter(max)],
          autocorrect: false,
          enableSuggestions: keyboard == null,
          keyboardAppearance: Brightness.dark,
          onChanged: onChanged,
          onSubmitted: (_) => _submit(),
          cursorColor: AppColors.onSolid,
          style: FeedText.s16.tint(AppColors.onSolid),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: FeedText.s16.tint(AppColors.onSolid.withValues(alpha: .55)),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 6),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: AppColors.onSolid.withValues(alpha: .8))),
            focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.onSolid, width: 2)),
          ),
        ),
      ),
    ],
  );
}
