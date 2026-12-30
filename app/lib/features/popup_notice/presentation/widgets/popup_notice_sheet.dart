import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/popup_notice.dart';

/// [hide]는 "다시 보지 않기"에 체크했는지, [detail]은 "자세히 보기"를 눌렀는지다.
typedef PopupChoice = ({bool hide, bool detail});

Future<PopupChoice> showPopupNotice(BuildContext context, PopupNotice notice) async {
  // 판 밖을 누르거나 끌어내려 닫아도 체크한 것을 지킨다
  var hide = false;
  final detail = await showAppBottomSheet<bool>(
    context,
    builder: (_) => _PopupNoticeSheet(notice: notice, onHideChanged: (value) => hide = value),
  );
  return (hide: hide, detail: detail ?? false);
}

class _PopupNoticeSheet extends StatefulWidget {
  const _PopupNoticeSheet({required this.notice, required this.onHideChanged});

  final PopupNotice notice;
  final ValueChanged<bool> onHideChanged;

  @override
  State<_PopupNoticeSheet> createState() => _PopupNoticeSheetState();
}

class _PopupNoticeSheetState extends State<_PopupNoticeSheet> {
  bool _hide = false;

  void _setHide(bool? value) {
    setState(() => _hide = value!);
    widget.onHideChanged(_hide);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasLink = widget.notice.url != null;
    // 큰 글자에서는 버튼 이름이 끊기지 않게 위아래로 놓는다
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final close = AppButton(label: '닫기', neutral: hasLink, onPressed: () => Navigator.pop(context));
    final detail = AppButton(label: '자세히 보기', onPressed: () => Navigator.pop(context, true));
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s24, 0, AppSpace.s24, AppSpace.s24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 글이 길어도 버튼은 늘 보이게 글만 밀어 본다
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset('assets/avatars/GATE.webp', width: 64, excludeFromSemantics: true),
                  const SizedBox(height: AppSpace.s12),
                  Semantics(header: true, child: Text(keepWords(widget.notice.title), style: textTheme.headlineSmall)),
                  const SizedBox(height: AppSpace.s8),
                  Text(keepWords(widget.notice.body), style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s15)),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s12),
          // CheckboxListTile은 체크 칸이 안쪽으로 들어가 글과 왼쪽이 맞지 않는다
          MergeSemantics(
            child: InkWell(
              onTap: () => _setHide(!_hide),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  spacing: AppSpace.s10,
                  children: [
                    SizedBox.square(
                      dimension: Checkbox.width,
                      child: Checkbox(value: _hide, onChanged: _setHide),
                    ),
                    Expanded(
                      child: Text('다시 보지 않기', style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s15)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s4),
          if (!hasLink)
            close
          else if (large) ...[
            detail,
            const SizedBox(height: AppSpace.s8),
            close,
          ] else
            Row(
              spacing: AppSpace.s8,
              children: [
                Expanded(flex: 2, child: close),
                Expanded(flex: 3, child: detail),
              ],
            ),
        ],
      ),
    );
  }
}
