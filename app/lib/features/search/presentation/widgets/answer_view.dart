import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../domain/entities/search_answer.dart';
import 'marked_text.dart';
import 'source_list.dart';

/// 찾아낸 답 하나와 그 출처. 두 답을 나란히 보여도 출처 번호가 제 답의 출처로만 가게 상태를 답마다 따로 둔다.
class AnswerView extends StatefulWidget {
  const AnswerView({super.key, required this.answer});

  final SearchAnswer answer;

  @override
  State<AnswerView> createState() => _AnswerViewState();
}

class _AnswerViewState extends State<AnswerView> {
  var _rowKeys = <GlobalKey>[];
  final _taps = <TapGestureRecognizer>[];
  int? _highlighted;
  Timer? _flash;

  @override
  void dispose() {
    _flash?.cancel();
    _disposeTaps();
    super.dispose();
  }

  void _disposeTaps() {
    for (final tap in _taps) {
      tap.dispose();
    }
    _taps.clear();
  }

  // 출처 번호를 누르면 아래 그 출처 줄로 옮겨 가 잠깐 짚어 준다
  void _jump(int index) {
    final row = _rowKeys[index].currentContext;
    if (row != null) {
      Scrollable.ensureVisible(row, alignment: 0.5, duration: AppMotion.of(context, AppMotion.normal));
    }
    setState(() => _highlighted = index);
    _flash?.cancel();
    _flash = Timer(AppMotion.highlight, () => setState(() => _highlighted = null));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final message = textTheme.titleLarge?.copyWith(height: 1.55);
    final answer = widget.answer;
    if (_rowKeys.length != answer.sources.length) {
      _rowKeys = [for (final _ in answer.sources) GlobalKey()];
    }
    _disposeTaps();
    final heading = textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold, color: colors.fgSubtle);
    final marked = TextStyle(fontWeight: AppFont.bold, backgroundColor: colors.bgBrandWeak);
    final numbers = {for (final (index, source) in answer.sources.indexed) source.sid: index};
    List<InlineSpan> spans(String text) => [
      for (final piece in splitWhen(text)) TextSpan(text: keepWords(piece.text), style: piece.mark ? marked : null),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpace.s16,
          children: [for (final step in answer.steps) Text('${step.label} · ${step.count}건', style: heading)],
        ),
        const SizedBox(height: AppSpace.s12),
        for (final (index, sentence) in answer.sentences.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s12),
            child: Text.rich(
              TextSpan(
                children: [
                  ...spans(sentence.text),
                  for (final number in sentence.sources.map((sid) => numbers[sid]).nonNulls) _citation(number),
                ],
              ),
              style: message?.copyWith(fontWeight: index == 0 ? AppFont.bold : AppFont.regular),
            ),
          ),
        if (answer.nextAction.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: AppSpace.s8),
            padding: const EdgeInsets.only(left: AppSpace.s14),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: colors.fgBrand, width: 3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s4,
              children: [
                Text('다음에 할 일', style: heading),
                Text.rich(TextSpan(children: spans(answer.nextAction)), style: textTheme.bodyLarge),
              ],
            ),
          ),
        const SizedBox(height: AppSpace.s20),
        Text('출처', style: heading),
        SourceList(sources: answer.sources, rowKeys: _rowKeys, highlighted: _highlighted),
      ],
    );
  }

  InlineSpan _citation(int index) {
    final tap = TapGestureRecognizer()..onTap = () => _jump(index);
    _taps.add(tap);
    return TextSpan(
      // 번호만 다음 줄로 떨어지지 않게 줄이 안 바뀌는 빈칸으로 붙인다
      text: '\u2060\u00A0${index + 1}\u00A0',
      semanticsLabel: '출처 ${index + 1}',
      recognizer: tap,
      style: TextStyle(fontSize: AppFont.s14, fontWeight: AppFont.bold, color: context.colors.fgBrand),
    );
  }
}
