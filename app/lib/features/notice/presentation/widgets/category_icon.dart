import '../../domain/entities/notice_category.dart';

/// 분류 아이콘의 선. LineIcon으로 그린다. web/lib/interests.ts와 같고, 일반만 다르다(확성기는 머리줄의 공지 아이콘이다).
extension CategoryIcon on NoticeCategory {
  String get iconPath => switch (this) {
    NoticeCategory.academic =>
      'M12 7c-2-1.6-4.6-2-7-1.6v12c2.4-.4 5 0 7 1.6 2-1.6 4.6-2 7-1.6v-12c-2.4-.4-5 0-7 1.6zM12 7v12',
    NoticeCategory.scholarship =>
      'M2.5 9.5 12 5l9.5 4.5L12 14zM6.5 11.5v4.3c1.5 1.4 3.4 2.2 5.5 2.2s4-.8 5.5-2.2v-4.3M21.5 9.5v5',
    NoticeCategory.contest =>
      'M8 4h8v5.5a4 4 0 0 1-8 0zM8 6H5v1a3 3 0 0 0 3 3M16 6h3v1a3 3 0 0 1-3 3M12 13.5V17M10 17h4v3h-4zM8 20h8',
    NoticeCategory.extracurricular => 'M12 4l2.4 5 5.4.7-4 3.8 1 5.4L12 16.3 7.2 18.9l1-5.4-4-3.8 5.4-.7z',
    NoticeCategory.exchange => 'M17.8 19.2 16 11l3.5-3.5C21 6 21.5 4 21 3c-1-.5-3 0-4.5 1.5L13 8 4.8 6.2c-.5-.1-.9.1-1.1.5l-.3.5c-.2.5-.1 1 .3 1.3L9 12l-2 3H4l-1 1 3 2 2 3 1-1v-3l3-2 3.5 5.3c.3.4.8.5 1.3.3l.5-.2c.4-.3.6-.7.5-1.2z',
    NoticeCategory.internship => 'M5.5 8h13a2 2 0 0 1 2 2v7a2 2 0 0 1-2 2h-13a2 2 0 0 1-2-2v-7a2 2 0 0 1 2-2zM9 8V6a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2M3.5 13h17',
    NoticeCategory.research => 'M10 4h4M10.5 4v5.5L5.5 18a1.4 1.4 0 0 0 1.2 2h10.6a1.4 1.4 0 0 0 1.2-2l-5-8.5V4M8 15h8',
    NoticeCategory.club => 'M9 11a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM3.5 19a5.5 5.5 0 0 1 11 0M16 5.3a3 3 0 0 1 0 5.4M17.5 14.2a5.5 5.5 0 0 1 3 4.8',
    NoticeCategory.startup => 'M9.4 17h5.2M10 20h4M8.5 14a6 6 0 1 1 7 0c-.6.5-.9 1.2-.9 2v1H9.4v-1c0-.8-.3-1.5-.9-2z',
    NoticeCategory.education =>
      'M12 4a5.5 5.5 0 1 0 0 11 5.5 5.5 0 0 0 0-11zM9 14.2l-1.5 6.3 4.5-2.5 4.5 2.5-1.5-6.3M9.8 9.6l1.5 1.5 2.9-3',
    NoticeCategory.activity => 'M9 3l3 5 3-5M7 8h10a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1V9a1 1 0 0 1 1-1zM12 11a1.7 1.7 0 1 0 0 3.4 1.7 1.7 0 0 0 0-3.4zM9.5 17.5h5',
    NoticeCategory.general => 'M7 4h7l4 4v12H7zM10.5 12h4M10.5 16h4',
  };
}
