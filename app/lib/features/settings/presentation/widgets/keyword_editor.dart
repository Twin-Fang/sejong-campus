import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../domain/entities/notification_settings.dart';

/// 키워드를 넣고 뺀다. [onChanged]는 저장했으면 true를 준다.
class KeywordEditor extends StatefulWidget {
  const KeywordEditor({super.key, required this.keywords, required this.enabled, required this.onChanged});

  final List<String> keywords;
  final bool enabled;
  final Future<bool> Function(List<String> keywords) onChanged;

  @override
  State<KeywordEditor> createState() => _KeywordEditorState();
}

class _KeywordEditorState extends State<KeywordEditor> {
  final _input = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _add(String text) async {
    final keyword = text.trim();
    if (_busy || keyword.isEmpty) return;
    if (keyword.length < NotificationSettings.minKeywordLength) {
      return showErrorNotice(context, '키워드는 ${NotificationSettings.minKeywordLength}자부터 적어 주세요.');
    }
    if (widget.keywords.contains(keyword)) return showErrorNotice(context, '이미 넣은 키워드예요.');
    if (await _save([...widget.keywords, keyword])) _input.clear();
  }

  // 목록 전체를 보내므로 앞의 저장이 끝난 뒤에 다음 것을 받는다
  Future<bool> _save(List<String> keywords) async {
    if (_busy) return false;
    setState(() => _busy = true);
    final saved = await widget.onChanged(keywords);
    if (mounted) setState(() => _busy = false);
    return saved && mounted;
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled && !_busy;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s10,
        children: [
          Text(
            '제목에 키워드가 있는 공지를 알려 드려요 · ${widget.keywords.length}/${NotificationSettings.maxKeywords}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (widget.keywords.isNotEmpty)
            Wrap(
              spacing: AppSpace.s8,
              children: [
                for (final keyword in widget.keywords)
                  InputChip(
                    label: Text(keyword),
                    isEnabled: enabled,
                    deleteButtonTooltipMessage: '$keyword 빼기',
                    onDeleted: () => _save([
                      for (final other in widget.keywords)
                        if (other != keyword) other,
                    ]),
                  ),
              ],
            ),
          if (widget.enabled && widget.keywords.length < NotificationSettings.maxKeywords)
            AppTextField(
              hint: '키워드 넣기 (예: 교환학생)',
              controller: _input,
              maxLength: NotificationSettings.maxKeywordLength,
              textInputAction: TextInputAction.done,
              onSubmitted: _add,
            ),
        ],
      ),
    );
  }
}
