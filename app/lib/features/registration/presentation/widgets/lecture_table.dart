import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../timetable/domain/entities/timetable.dart';
import 'school_colors.dart';
import 'school_parts.dart';

/// 학교 화면처럼 "목13:00-14:00(교수/강의실)"로 쓴다. 정해지지 않은 것은 비워 둔다.
String _timeAndPlace(Lecture lecture) {
  final times = lecture.slots.isEmpty ? '' : timeText(lecture.slots).replaceAll(' ', '').replaceAll('~', '-');
  final place = [lecture.instructor, lecture.room].where((it) => it.isNotEmpty).join('/');
  return '${times.replaceAll(',', ', ')}${place.isEmpty ? '' : '($place)'}';
}

/// 수강대상교과목과 수강신청내역의 표.
class LectureTable extends StatelessWidget {
  const LectureTable({
    super.key,
    required this.lectures,
    required this.focusedKey,
    required this.actionLabel,
    required this.onFocus,
    required this.onSeats,
    required this.onAction,
  });

  final List<Lecture> lectures;
  final String? focusedKey;

  /// 붉은 버튼의 이름("신청", "삭제").
  final String actionLabel;
  final ValueChanged<Lecture> onFocus;
  final ValueChanged<Lecture> onSeats;
  final ValueChanged<Lecture> onAction;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 64),
    decoration: const BoxDecoration(
      border: Border(
        top: BorderSide(color: SchoolColors.frame, width: 2),
        left: BorderSide(color: SchoolColors.line),
        right: BorderSide(color: SchoolColors.line),
        bottom: BorderSide(color: SchoolColors.line),
      ),
    ),
    child: lectures.isEmpty
        ? Center(
            heightFactor: 1,
            child: FractionallySizedBox(
              widthFactor: 0.76,
              child: Container(
                constraints: const BoxConstraints(minHeight: 28),
                alignment: Alignment.center,
                decoration: BoxDecoration(border: Border.all(color: SchoolColors.emptyLine)),
                child: Text('조회된 내역이 없습니다.', style: schoolText.copyWith(color: SchoolColors.subtleText)),
              ),
            ),
          )
        : Column(children: [for (final (index, lecture) in lectures.indexed) _row(context, index, lecture)]),
  );

  Widget _row(BuildContext context, int index, Lecture lecture) {
    final narrow = isNarrow(context);
    final small = schoolText.copyWith(
      fontSize: 12,
      height: 17 / 12,
      letterSpacing: narrow ? -0.4 : null,
      color: SchoolColors.subtleText,
    );
    final name = small.copyWith(
      fontSize: 14,
      height: 19 / 14,
      letterSpacing: 0,
      color: SchoolColors.ink,
      fontWeight: FontWeight.w600,
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onFocus(lecture),
      child: Container(
        decoration: BoxDecoration(
          color: lecture.key == focusedKey ? SchoolColors.rowFocus : SchoolColors.background,
          border: index == lectures.length - 1 ? null : const Border(bottom: BorderSide(color: SchoolColors.rowLine)),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 28,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: SchoolColors.rowNumber,
                  border: Border(right: BorderSide(color: SchoolColors.rowLine)),
                ),
                child: Text('${index + 1}', style: schoolText.copyWith(color: SchoolColors.subtleText)),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 7, horizontal: narrow ? 6 : 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _line(keepWords(lecture.name), name),
                      _line(
                        '${lecture.courseNumber}-${lecture.section} · ${lecture.category} · '
                        '${lecture.credits.toStringAsFixed(1)}',
                        small,
                      ),
                      if (_timeAndPlace(lecture) case final text when text.isNotEmpty) _line(text, small),
                    ],
                  ),
                ),
              ),
              Center(
                child: SchoolButton(
                  '수강인원',
                  kind: SchoolButtonKind.navy,
                  width: narrow ? 56 : 62,
                  fontSize: 13,
                  semanticsLabel: '${lecture.name} 수강인원',
                  onPressed: () => onSeats(lecture),
                ),
              ),
              SizedBox(width: narrow ? 4 : 6),
              Center(
                child: SchoolButton(
                  actionLabel,
                  width: narrow ? 54 : 62,
                  semanticsLabel: '${lecture.name} $actionLabel',
                  onPressed: () => onAction(lecture),
                ),
              ),
              SizedBox(width: narrow ? 6 : 8),
            ],
          ),
        ),
      ),
    );
  }

  // 한글과 숫자의 글꼴이 달라도 줄 높이를 같게 한다
  Widget _line(String text, TextStyle style) =>
      Text(text, style: style, strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true));
}
