import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';

/// 강의평 줄과 찾기 칸은 화면 끝에서 9까지 넓게 쓰고, 글은 거기서 11 안쪽(화면 끝에서 20)에 놓는다.
const reviewEdge = 9.0;
const reviewInset = 11.0;

/// 강의평 화면의 글자. [line]은 줄 높이다.
TextStyle reviewText(
  BuildContext context, {
  double size = AppFont.s14,
  double line = 20,
  Color? color,
  bool bold = false,
}) => TextStyle(
  fontSize: size,
  height: (line - 1) / size,
  // Flutter가 줄의 위아래를 저마다 올림해 한 줄이 1 커진다. 정한 높이가 나오게 1을 뺀다
  leadingDistribution: TextLeadingDistribution.even,
  letterSpacing: 0,
  fontWeight: bold ? AppFont.bold : AppFont.regular,
  color: color ?? context.colors.fgNeutral,
);

/// 첫 화면의 구역 제목.
class ReviewHeading extends StatelessWidget {
  const ReviewHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(reviewInset, 28, reviewInset, 0),
    child: Semantics(
      header: true,
      child: Text(text, style: reviewText(context, size: AppFont.s21, line: 30, bold: true)),
    ),
  );
}
