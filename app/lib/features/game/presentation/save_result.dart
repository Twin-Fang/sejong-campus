import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_font.dart';
import '../../../core/widgets/image_viewer.dart';
import '../../../core/widgets/notice_toast.dart';
import '../domain/entities/game.dart';
import 'widgets/game_colors.dart';

const _width = 1080.0;
const _margin = 88.0;
const _row = 84.0;
const _most = _width - _margin * 2;

/// 결과를 그림으로 그려 저장한다. [room]은 같이 하는 방의 이름과 몇 번째인지다. 웹의 saveImage.ts와 같은 그림이다.
Future<void> saveResult(
  BuildContext context,
  GameType game,
  GameResult result, {
  ({String name, int number})? room,
}) async {
  final ladder = result is LadderResult ? result : null;
  final height = 760 + (ladder?.names.length ?? 0) * _row;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..drawColor(game.tone, BlendMode.src);
  void write(
    String text,
    double baseline,
    double size,
    FontWeight weight, {
    Color color = inkColor,
    bool toRight = false,
    double most = _most,
  }) {
    final painter = TextPainter(textDirection: TextDirection.ltr);
    // 긴 글은 줄여서 한 줄에 담는다
    for (var fit = size; fit > 20; fit -= 2) {
      painter
        ..text = TextSpan(
          text: text,
          style: TextStyle(fontSize: fit, fontWeight: weight, color: color),
        )
        ..layout();
      if (painter.width <= most) break;
    }
    final top = baseline - painter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    painter
      ..paint(canvas, Offset(toRight ? _width - _margin - painter.width : _margin, top))
      ..dispose();
  }

  write('${game.label}${room == null ? '' : ' · ${room.number}번째 결과'}', 150, 44, AppFont.bold, color: softInkColor);
  if (room != null) write(room.name, 216, 40, AppFont.semibold, color: softInkColor);
  write(result.title, 400, 128, AppFont.extraBold);
  if (result.detail.isNotEmpty) write(result.detail, 490, 56, AppFont.bold, color: context.colors.fgBrand);
  if (ladder != null) {
    for (final (i, name) in ladder.names.indexed) {
      write(name, 600 + i * _row, 44, AppFont.bold, most: _most / 2);
      write(
        ladder.outcomeOf(i),
        600 + i * _row,
        44,
        AppFont.semibold,
        color: softInkColor,
        toRight: true,
        most: _most / 2,
      );
    }
  }
  write('세종캠퍼스 미니게임', height - 80, 38, AppFont.bold, color: softInkColor);

  final picture = recorder.endRecording();
  final image = await picture.toImage(_width.round(), height.round());
  picture.dispose();
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (!context.mounted) return;
  if (png == null) return showErrorNotice(context, '그림을 만들지 못했어요. 다시 시도해 주세요.');
  await saveFile(context, (name: '${game.label}.png', contentType: 'image/png', bytes: png.buffer.asUint8List()));
}
