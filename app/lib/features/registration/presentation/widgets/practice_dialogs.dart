import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../timetable/domain/entities/timetable.dart';
import '../../domain/registration.dart';
import 'school_colors.dart';
import 'school_parts.dart';

// 창의 글은 학교 수강신청 화면의 말을 그대로 쓴다
String applyMessage(String name) => '선택한 과목을 수강신청 하시겠습니까?\n\n교과목명(Course Title) : $name';
String deleteMessage(String name) => '선택한 과목을 삭제 하시겠습니까?\n\n교과목명(Course Title) : $name';
const earlyMessage = '서비스 기간이 아닙니다.';
const outcomeMessages = {
  Outcome.success:
      '과목이 신청 되었습니다. 수강신청내역을 재 조회 하시겠습니까?\n\n'
      '※ 취소를 선택하실 경우 [수강신청내역]이 갱신되지 않습니다.\n\n'
      '취소를 선택하실 경우 수강신청 최종 완료 후 반드시 [수강신청내역] 재 조회를 눌러 신청내역을 확인하세요. '
      '[수강신청내역]에 조회된 과목만이 정상적으로 수강신청된 과목입니다.',
  Outcome.full: '수강여석이 없습니다!',
  Outcome.wrongCode: '입력하신 코드가 일치하지 않습니다.',
  Outcome.already: '이미 수강신청된 과목입니다!',
};

/// 창의 틀. 화면 위에서 84만큼 내려온 자리에 뜨고, 키보드로 자리가 모자라면 위로 올라간다.
class _SchoolDialog extends StatelessWidget {
  const _SchoolDialog({
    this.title = '',
    this.titleWeight = FontWeight.w700,
    required this.bodyHeight,
    required this.body,
    required this.buttons,
    required this.onClose,
  });

  static const _top = 84.0, _frameHeight = 111.0;

  final String title;
  final FontWeight titleWeight;

  /// 머리줄과 버튼 줄을 뺀 높이. 글이 길면 더 늘어난다.
  final double bodyHeight;
  final Widget body;
  final List<Widget> buttons;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, space) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(12, (space.maxHeight - bodyHeight - _frameHeight).clamp(0, _top), 12, 0),
      child: Center(
        child: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 370),
            decoration: BoxDecoration(
              color: SchoolColors.background,
              border: Border.all(color: SchoolColors.text, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  constraints: const BoxConstraints(minHeight: 47),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: SchoolColors.fieldLine)),
                  ),
                  padding: const EdgeInsets.only(left: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            title,
                            style: schoolText.copyWith(
                              fontSize: 15,
                              letterSpacing: -0.6,
                              fontWeight: titleWeight,
                              color: SchoolColors.ink,
                            ),
                          ),
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: '닫기',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onClose,
                          child: SizedBox.square(
                            dimension: 44,
                            child: Center(child: SchoolIcon.close.draw(17, SchoolColors.focusLine)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: bodyHeight),
                  child: body,
                ),
                Container(
                  height: 58,
                  margin: const EdgeInsets.fromLTRB(2, 0, 2, 2),
                  padding: const EdgeInsets.only(right: 10),
                  color: SchoolColors.locked,
                  child: Row(mainAxisAlignment: MainAxisAlignment.end, spacing: 8, children: buttons),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

SchoolButton _footButton(String label, VoidCallback onPressed, {bool red = false}) => SchoolButton(
  label,
  kind: red ? SchoolButtonKind.red : SchoolButtonKind.outline,
  minWidth: 76,
  fontSize: 15,
  onPressed: onPressed,
);

/// 매크로방지 코드입력 창. [code]가 null이면 아직 만드는 중이다.
class CodeDialog extends StatefulWidget {
  const CodeDialog({
    super.key,
    required this.code,
    required this.onRegenerate,
    required this.onSubmit,
    required this.onClose,
  });

  final String? code;
  final VoidCallback onRegenerate;
  final ValueChanged<String> onSubmit;
  final VoidCallback onClose;

  @override
  State<CodeDialog> createState() => _CodeDialogState();
}

class _CodeDialogState extends State<CodeDialog> {
  final _typed = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(CodeDialog old) {
    super.didUpdateWidget(old);
    if (widget.code == old.code) return;
    _typed.clear();
    if (widget.code != null) _focus.requestFocus();
  }

  @override
  void dispose() {
    _typed.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit() => _typed.text.isEmpty ? _focus.requestFocus() : widget.onSubmit(_typed.text);

  @override
  Widget build(BuildContext context) {
    final code = widget.code;
    final label = schoolText.copyWith(fontSize: 14);
    return _SchoolDialog(
      title: '매크로방지 코드입력 (Anti-macro code input)',
      bodyHeight: 189,
      onClose: widget.onClose,
      buttons: [_footButton('코드입력', _submit), _footButton('닫기', widget.onClose)],
      body: Padding(
        padding: const EdgeInsets.fromLTRB(10, 5, 10, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 36,
              child: Row(
                spacing: 16,
                children: [
                  Expanded(
                    child: Row(
                      spacing: 4,
                      children: [
                        Expanded(child: _label('생성된 코드', label)),
                        SchoolButton('재생성', width: 64, height: 36, onPressed: widget.onRegenerate),
                      ],
                    ),
                  ),
                  Expanded(child: ExcludeSemantics(child: _label('생성된 코드 입력', label))),
                ],
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 54,
              child: Row(
                spacing: 16,
                children: [
                  Expanded(
                    child: code == null
                        ? const SizedBox()
                        : Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              width: 132,
                              height: 54,
                              padding: const EdgeInsets.only(left: 11, bottom: 4),
                              alignment: Alignment.centerLeft,
                              decoration: const BoxDecoration(gradient: SchoolColors.codeGradient),
                              child: Text(
                                code,
                                semanticsLabel: '생성된 코드 ${code.split('').join(' ')}',
                                textScaler: TextScaler.noScaling,
                                style: schoolText.copyWith(
                                  fontSize: 35,
                                  letterSpacing: -3,
                                  fontWeight: FontWeight.w700,
                                  color: SchoolColors.codeText,
                                ),
                              ),
                            ),
                          ),
                  ),
                  Expanded(child: _input()),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              keepWords('※ 코드가 표시되지 않는 경우 잠시 기다리거나 매크로방지 코드 입력 창을 닫고 새로 열어주세요.'),
              style: schoolText.copyWith(fontSize: 12.5, height: 19 / 12.5, letterSpacing: 0, color: SchoolColors.ink),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text, TextStyle style) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: BarLabel(text, style: style, barHeight: 12),
    ),
  );

  // 학교 화면처럼 숫자만 받고, 키보드의 완료가 아니라 코드입력을 눌러야 한다
  Widget _input() => RequiredCorner(
    child: Container(
      height: 54,
      alignment: Alignment.center,
      padding: EdgeInsets.symmetric(horizontal: _focus.hasFocus ? 12 : 13),
      decoration: BoxDecoration(
        color: _focus.hasFocus ? SchoolColors.focusField : SchoolColors.background,
        border: _focus.hasFocus
            ? Border.all(color: SchoolColors.focusLine, width: 2)
            : Border.all(color: SchoolColors.line),
        borderRadius: _focus.hasFocus ? BorderRadius.circular(2) : null,
      ),
      child: Semantics(
        label: '생성된 코드 입력',
        child: TextField(
          controller: _typed,
          focusNode: _focus,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
          onEditingComplete: () {},
          cursorColor: SchoolColors.focusLine,
          style: schoolText.copyWith(fontSize: 20),
          decoration: const InputDecoration.collapsed(hintText: null),
        ),
      ),
    ),
  );
}

enum MessageSize {
  confirm(179),
  done(293),
  alert(139);

  const MessageSize(this.bodyHeight);

  final double bodyHeight;
}

/// 그림과 글이 있는 창. [onCancel]이 없으면 확인 버튼만 있다.
class MessageDialog extends StatelessWidget {
  const MessageDialog({super.key, required this.size, required this.text, required this.onConfirm, this.onCancel});

  final MessageSize size;
  final String text;
  final VoidCallback onConfirm;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final alert = size == MessageSize.alert;
    final style = schoolText.copyWith(fontSize: 14, height: 22 / 14, letterSpacing: 0);
    return _SchoolDialog(
      bodyHeight: size.bodyHeight,
      onClose: onCancel ?? onConfirm,
      buttons: [
        if (onCancel case final onCancel?) _footButton('취소', onCancel),
        _footButton('확인', onConfirm, red: true),
      ],
      body: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: alert ? SchoolColors.alertIcon : SchoolColors.okIcon,
                shape: BoxShape.circle,
              ),
              child: (alert ? SchoolIcon.alert : SchoolIcon.check).draw(20, SchoolColors.background),
            ),
            const SizedBox(height: 13),
            Text(
              keepWords(text),
              textAlign: TextAlign.center,
              style: style,
              strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
            ),
          ],
        ),
      ),
    );
  }
}

/// 수강인원 창. [seats]가 null이면 아직 불러오는 중이라 칸이 비어 있다.
class SeatsDialog extends StatelessWidget {
  const SeatsDialog({super.key, required this.lecture, required this.term, required this.seats, required this.onClose});

  final Lecture lecture;
  final Term term;
  final ({int enrolled, int left})? seats;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final seats = this.seats;
    String shown(String value) => seats == null ? '' : value;
    return _SchoolDialog(
      title: '수강인원',
      titleWeight: FontWeight.w600,
      bodyHeight: 281,
      onClose: onClose,
      buttons: [_footButton('닫기', onClose)],
      body: Padding(
        padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
        child: Column(
          spacing: 12,
          children: [
            _box([
              [_Field('조직분류', shown('학부')), _Field('년도', shown('${term.year}')), _Field('학기', shown(term.name))],
              // 개설 강의 자료에 학년이 없어 비워 둔다
              [_Field('개설학과전공', shown(lecture.department), flex: 2), const _Field('학년(학기)', '')],
              [
                _Field('교과목번호-분반', shown('${lecture.courseNumber}-${lecture.section}'), shrinks: true),
                _Field('교과목명', shown(lecture.name), flex: 2),
              ],
            ]),
            _box([
              [
                _Field('총 수강인원', '${seats?.enrolled ?? ''}', centered: true),
                _Field('남은 자리', '${seats?.left ?? ''}', centered: true, labelColor: SchoolColors.seatsLeft),
              ],
            ]),
          ],
        ),
      ),
    );
  }

  Widget _box(List<List<_Field>> rows) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(border: Border.all(color: SchoolColors.frame)),
    child: LayoutBuilder(
      builder: (context, space) => Column(
        spacing: 8,
        children: [
          for (final row in rows)
            Row(
              spacing: 8,
              children: [
                for (final field in row)
                  // 두 칸을 쓰는 항목도 위아래 줄의 칸과 맞게 사이의 빈틈까지 센다
                  SizedBox(width: _columnWidth(space.maxWidth, row) * field.flex + 8 * (field.flex - 1), child: field),
              ],
            ),
        ],
      ),
    ),
  );

  double _columnWidth(double width, List<_Field> row) {
    final columns = row.fold(0, (sum, field) => sum + field.flex);
    return (width - 8 * (columns - 1)) / columns;
  }
}

class _Field extends StatelessWidget {
  const _Field(
    this.label,
    this.value, {
    this.flex = 1,
    this.centered = false,
    this.shrinks = false,
    this.labelColor = SchoolColors.text,
  });

  final String label;
  final String value;
  final int flex;
  final bool centered;

  /// 끝까지 보여야 하는 값은 칸이 좁으면 글자를 줄인다.
  final bool shrinks;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      value,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: schoolText.copyWith(fontSize: centered ? 15 : 13),
    );
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 3,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(label, style: schoolText.copyWith(fontSize: 12, color: labelColor)),
          ),
          Container(
            constraints: const BoxConstraints(minHeight: 30),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: centered ? Alignment.center : Alignment.centerLeft,
            decoration: BoxDecoration(
              color: SchoolColors.field,
              border: Border.all(color: SchoolColors.fieldLine),
            ),
            child: shrinks ? FittedBox(fit: BoxFit.scaleDown, child: text) : text,
          ),
        ],
      ),
    );
  }
}

/// 서비스 접속대기 창. [progress]는 0에서 1까지다.
class QueueDialog extends StatelessWidget {
  const QueueDialog({
    super.key,
    required this.ahead,
    required this.seconds,
    required this.progress,
    required this.onStop,
  });

  // 뒤에 서는 사람은 연습에 쓰지 않는 숫자라 보이기만 한다
  static const _behindAtEnd = 2400;

  final int ahead;
  final double seconds;
  final double progress;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final base = schoolText.copyWith(fontSize: 13, letterSpacing: 0, color: SchoolColors.mutedText);
    final left = max(1, (seconds * (1 - progress)).ceil());
    const accent = TextStyle(color: SchoolColors.queueAccent);
    const count = TextStyle(color: SchoolColors.queueCount, fontWeight: FontWeight.w700);
    return Center(
      child: SingleChildScrollView(
        child: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 438, minHeight: 376),
            margin: const EdgeInsets.symmetric(horizontal: 10),
            padding: const EdgeInsets.fromLTRB(10, 43, 10, 43),
            color: SchoolColors.background,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text.rich(
                  const TextSpan(
                    text: '서비스 ',
                    children: [
                      TextSpan(text: '접속대기 중', style: accent),
                      TextSpan(text: '입니다.'),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  style: base.copyWith(
                    fontSize: 21,
                    height: 34 / 21,
                    letterSpacing: 0.3,
                    fontWeight: FontWeight.w700,
                    color: SchoolColors.fieldText,
                  ),
                ),
                const SizedBox(height: 3),
                Text.rich(
                  TextSpan(
                    text: '예상대기시간 : ',
                    children: [
                      TextSpan(
                        text: '$left'.padLeft(2, '0'),
                        style: accent.copyWith(
                          fontSize: 31,
                          height: 40 / 31,
                          fontWeight: FontWeight.w300,
                          letterSpacing: -1,
                        ),
                      ),
                      const TextSpan(
                        text: '초',
                        style: TextStyle(fontWeight: FontWeight.w400),
                      ),
                    ],
                  ),
                  style: base.copyWith(
                    fontSize: 17,
                    letterSpacing: 0,
                    fontWeight: FontWeight.w700,
                    color: SchoolColors.fieldText,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 270,
                  height: 8,
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(color: SchoolColors.fieldLine, borderRadius: BorderRadius.circular(4)),
                  child: FractionallySizedBox(
                    widthFactor: progress,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: SchoolColors.queueAccent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text.rich(
                  TextSpan(
                    text: '고객님 앞에 ',
                    children: [
                      TextSpan(
                        text: commaText((ahead * (1 - progress)).round()),
                        style: count.copyWith(fontSize: 23, height: 36 / 23),
                      ),
                      TextSpan(
                        text: '명',
                        style: count.copyWith(fontSize: 14, fontWeight: FontWeight.w400),
                      ),
                      const TextSpan(text: '  , 뒤에 '),
                      TextSpan(
                        text: '${commaText(1 + (progress * _behindAtEnd).round())}명',
                        style: count.copyWith(fontSize: 14),
                      ),
                      TextSpan(text: keepWords(' 의 대기자가 있습니다.')),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  style: base,
                ),
                Text(
                  keepWords('현재 접속 사용자가 많아 대기 중이며, 잠시만 기다리시면\n서비스로 자동 접속 됩니다.'),
                  textAlign: TextAlign.center,
                  style: base.copyWith(height: 24 / 13),
                ),
                const SizedBox(height: 12),
                Semantics(
                  button: true,
                  label: '중지',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onStop,
                    child: Container(
                      width: 84,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(border: Border.all(color: SchoolColors.queueStopLine)),
                      child: Text.rich(
                        const TextSpan(
                          text: '× ',
                          style: TextStyle(fontSize: 12, color: SchoolColors.lockedLine),
                          children: [
                            TextSpan(
                              text: '중지',
                              style: TextStyle(fontSize: 14, color: SchoolColors.subtleText),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        style: base.copyWith(letterSpacing: 0),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  keepWords('재 접속하시면 대기시간이 더 길어집니다.'),
                  textAlign: TextAlign.center,
                  style: base.copyWith(fontSize: 14, height: 20 / 14, letterSpacing: 0),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
