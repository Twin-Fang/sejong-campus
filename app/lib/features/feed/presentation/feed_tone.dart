import 'package:flutter/material.dart';

import '../../../core/theme/app_font.dart';

/// 피드와 스토리 안에서만 쓰는 색. 앱의 테마와 따로 두고 여기 한곳에 모은다.
abstract final class FeedTone {
  static const ink = Color(0xFF0C1014);
  static const sub = Color(0xFF6A717A);
  static const line = Color(0xFFDBDFE5);
  static const fill = Color(0xFFF0F2F6);
  static const like = Color(0xFFFF3040);

  /// 지금 보는 사진의 점과 주 버튼.
  static const go = Color(0xFF465DFF);
  static const link = Color(0xFF394EEE);
  static const warn = Color(0xFFF7201D);
  static const badge = Color(0xFF202228);
  static const handle = Color(0xFF6C7580);

  /// 판과 창 뒤의 어두운 막.
  static const veil = Color(0xAB000000);

  /// 스토리와 올리기의 어두운 바탕.
  static const night = Color(0xFF0B1013);

  /// 안 본 스토리의 줄. 위에서 시계 방향으로 돈다.
  static const unseen = [
    Color(0xFFE101A8),
    Color(0xFFD300C5),
    Color(0xFFE101A8),
    Color(0xFFFE0169),
    Color(0xFFFFA100),
    Color(0xFFFFC500),
    Color(0xFFFFA300),
    Color(0xFFFF3C4A),
    Color(0xFFE101A8),
  ];
}

/// 피드와 스토리의 글자. 이름의 숫자가 크기다.
abstract final class FeedText {
  static const s14 = TextStyle(
    fontSize: AppFont.s14,
    height: 18 / 14,
    letterSpacing: 0,
    fontWeight: AppFont.regular,
    color: FeedTone.ink,
  );
  static const s12 = TextStyle(
    fontSize: AppFont.s12,
    height: 16 / 12,
    letterSpacing: 0,
    fontWeight: AppFont.regular,
    color: FeedTone.sub,
  );
  static const s16 = TextStyle(
    fontSize: AppFont.s16,
    height: 22 / 16,
    letterSpacing: 0,
    fontWeight: AppFont.regular,
    color: FeedTone.ink,
  );
}

extension FeedTextWeight on TextStyle {
  TextStyle get strong => copyWith(fontWeight: AppFont.semibold);

  TextStyle get medium => copyWith(fontWeight: FontWeight.w500);

  TextStyle tint(Color color) => copyWith(color: color);
}

/// 댓글 칸 위에서 한 번에 넣는 이모지.
const commentEmojis = ['❤️', '🙌', '🔥', '👏', '😢', '😍', '😮', '😂'];

/// 스토리의 답장 칸에서 바로 보내는 이모지. 웹과 같다.
const storyEmojis = ['😂', '😮', '😍', '😢', '👏', '🔥', '🎉', '💯'];

/// 피드와 스토리의 아이콘. 앱의 다른 아이콘보다 크고 24 칸을 채운다.
abstract final class FeedGlyph {
  static const heart =
      'M12 21 3.7 12.7a5.4 5.4 0 0 1 0-7.6 5.3 5.3 0 0 1 7.5 0l.8.9.8-.9a5.3 5.3 0 0 1 7.5 0 5.4 5.4 0 0 1 0 7.6Z';
  static const comment = 'M20.2 16.6A9.4 9.4 0 1 0 16.6 20.2L21.4 21.4Z';
  static const plane =
      'M4.2 3.5h15.6a1.4 1.4 0 0 1 1.2 2.1l-7.9 14.2a1.4 1.4 0 0 1-2.6-.4L8.9 11.3 3.2 5.9a1.4 1.4 0 0 1 1-2.4ZM8.9 11.3l6-3.5';
  static const link =
      'M10 14a4 4 0 0 0 5.7 0l3-3A4 4 0 0 0 13 5.3l-1.2 1.2M14 10a4 4 0 0 0-5.7 0l-3 3A4 4 0 0 0 11 18.7l1.2-1.2';
  static const share = 'M12 15.5V3M7.5 7 12 2.8 16.5 7M6 11H4.5v10h15V11H18';
  static const bookmark = 'M19.5 21 12 13.8 4.5 21V3h15Z';

  /// 길이가 다른 두 줄.
  static const more = 'M2 7.5h20M2 16.5h14';
  static const plus = 'M12 3v18M3 12h18';
  static const close = 'M3 3l18 18M21 3L3 21';
  static const grid =
      'M2.3.3h5v6.6h-5zM9.5.3h5v6.6h-5zM16.7.3h5v6.6h-5zM2.3 8.7h5v6.6h-5zM9.5 8.7h5v6.6h-5zM16.7 8.7h5v6.6h-5zM2.3 17.1h5v6.6h-5zM9.5 17.1h5v6.6h-5zM16.7 17.1h5v6.6h-5z';
  static const card =
      'M8 4H6a3 3 0 0 0-3 3v11a3 3 0 0 0 3 3h12a3 3 0 0 0 3-3V7a3 3 0 0 0-3-3h-2l-4-2.5ZM12 8a3 3 0 1 0 0 6a3 3 0 1 0 0-6M6.5 20.5a5.5 5.5 0 0 1 11 0';
  static const back = 'M15.5 3.5 7.5 12l8 8.5';
  static const next = 'M9 4l8 8-8 8';
  static const go = 'M3 12h18M14 5l7 7-7 7';
  static const send = 'M12 20V4M5 11l7-7 7 7';
  static const edit = 'M4 20l1-5L16.5 3.5a2 2 0 0 1 2.9 0l1.1 1.1a2 2 0 0 1 0 2.9L9 19ZM14 6l4 4';
  static const trash =
      'M4 6.5h16M9 6.5V4a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2.5M6 6.5 7 20a1.2 1.2 0 0 0 1.2 1h7.6A1.2 1.2 0 0 0 17 20l1-13.5M10 11v6M14 11v6';
  static const report =
      'M6 3h12a3 3 0 0 1 3 3v9a3 3 0 0 1-3 3h-3l-3 3-3-3H6a3 3 0 0 1-3-3V6a3 3 0 0 1 3-3ZM12 7v4.5M12 14.6v.1';
  static const block = 'M12 2.5a9.5 9.5 0 1 0 0 19a9.5 9.5 0 1 0 0-19M5.5 5.5l13 13';

  // 스토리 꾸미기
  static const sticker =
      'M21 13V7.5A4.5 4.5 0 0 0 16.5 3h-9A4.5 4.5 0 0 0 3 7.5v9A4.5 4.5 0 0 0 7.5 21H13ZM21 13h-4a4 4 0 0 0-4 4v4M8.5 9v1M15 9v1M8 14c1 1 2 1.5 3 1.6';
  static const sparkle =
      'M9 7.5c.7 3.6 1.7 4.7 5.5 5.5-3.8.8-4.8 1.9-5.5 5.5-.7-3.6-1.7-4.7-5.5-5.5 3.8-.8 4.8-1.9 5.5-5.5ZM17.5 2.5c.4 2.2 1.1 2.9 3.5 3.5-2.4.6-3.1 1.3-3.5 3.5-.4-2.2-1.1-2.9-3.5-3.5 2.4-.6 3.1-1.3 3.5-3.5ZM18 15c.3 1.5.8 2 2.5 2.5-1.7.5-2.2 1-2.5 2.5-.3-1.5-.8-2-2.5-2.5 1.7-.5 2.2-1 2.5-2.5Z';
  static const scribble = 'M4 17.5c3-4 6.5-10.5 9-9.5s-4 7.5-1.5 8.5 5.5-6 7.5-5-1.5 5 .5 5.5M13 8c1.5-2 4-4 6-3.5';
  static const dots = 'M6 12v.01M12 12v.01M18 12v.01';
  static const up = 'm5 15 7-7 7 7';
  static const down = 'm5 9 7 7 7-7';
  static const download = 'M12 3v12.5M7 11l5 5 5-5M4 20.5h16';
  static const fill = 'M4 4h16v16H4ZM4 14 14 4M4 20 20 4M10 20 20 10';
  static const alignCenter = 'M3 5h18M6 12h12M9 19h6';
  static const alignLeft = 'M3 5h18M3 12h12M3 19h8';
  static const alignRight = 'M3 5h18M9 12h12M13 19h8';
  static const dropper = 'm13 7 4 4M15 9l3.5-3.5a2.1 2.1 0 0 0-3-3L12 6M12.5 8 4.5 16 4 20l4-.5 8-8';
  static const picture =
      'M7 3h10a4 4 0 0 1 4 4v10a4 4 0 0 1-4 4H7a4 4 0 0 1-4-4V7a4 4 0 0 1 4-4ZM3.5 17 9 11.5l4 4 3-2.5 4.5 4M15.5 8v.01';
  static const frame = 'M4 3h16v18H4ZM7.5 6.5h9v9h-9Z';
  static const clock = 'M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18M12 7.5V12l3 2';
  static const day = 'M4 5h16v15.5H4ZM4 10h16M8.5 2.5v4M15.5 2.5v4';
  static const pen = 'M12 4 8.5 13v7h7v-7Z';
  static const marker = 'm9.5 9 5-3.5V11M8 13h8v7H8ZM9.5 11h5';
  static const neon = 'M12 11v9M12 4v.01M7.5 6v.01M16.5 6v.01M5.5 10.5v.01M18.5 10.5v.01M6.5 15v.01M17.5 15v.01';
  static const eraser = 'M8 4h8v16H8ZM8 12h8M10 16h4';
  static const at = 'M16 8v5.5a2.7 2.7 0 0 0 5.4 0V12a9.4 9.4 0 1 0-3.7 7.5M12 8a4 4 0 1 0 0 8a4 4 0 1 0 0-8';
  static const bars = 'M4 6h9M4 12h16M4 18h6';
  static const ask =
      'M12 3a9 9 0 0 0-7.7 13.6L3.5 21l4.5-1A9 9 0 1 0 12 3ZM9.5 9.7a2.5 2.5 0 1 1 3.7 2.2c-.8.4-1.2.9-1.2 1.7M12 16.5v.01';
  static const check = 'm4 12.5 5.5 5.5L20 6.5';
}
