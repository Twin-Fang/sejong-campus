package com.twinfang.sejongcampus.file.core;

import java.util.EnumSet;
import java.util.Set;
import lombok.Getter;
import lombok.RequiredArgsConstructor;
import org.springframework.util.unit.DataSize;

/** 파일을 쓰는 곳마다 폴더, 공개 여부, 받는 형식, 크기, 개수를 정한다. 폴더 이름은 저장된 파일의 경로라서 바꾸지 않는다 */
@Getter
@RequiredArgsConstructor
public enum FilePurpose {

  SHOWCASE_IMAGE("showcase", true, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(5), 1),
  EMOTICON_IMAGE("emoticon", true, EnumSet.of(FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(1), 1),
  CLUB_LOGO("club-logo", true, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(5), 1),
  CLUB_POST_IMAGE("club", true, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(5), 1),
  MARKET_IMAGE("market", true, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(5), 5),
  COMMUNITY_ATTACHMENT("community", false, EnumSet.allOf(FileType.class), DataSize.ofMegabytes(10), 5),
  CHAT_IMAGE("chat", false, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(10), 5),
  CHAT_FILE("chat-file", false, EnumSet.of(FileType.PDF, FileType.DOC, FileType.DOCX, FileType.XLS, FileType.XLSX, FileType.PPT, FileType.PPTX,
      FileType.HWP, FileType.HWPX), DataSize.ofMegabytes(10), 5),
  INQUIRY_IMAGE("inquiry", false, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(10), 5),
  FEED_IMAGE("feed", false, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(10), 10),
  STORY_IMAGE("story", false, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(10), 1),
  CLUB_EVENT_RECEIPT("club-receipt", false, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(10), 1),
  CLUB_EVENT_PHOTO("club-event", false, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(10), 10),
  // 익명으로 쓴 곳에는 주소를 주지 않는다. 로그인한 학생만 받는다
  PROFILE_PHOTO("profile-photo", false, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(5), 1),
  PROMOTION_IMAGE("promotion", true, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(5), 1),
  // 한 장 한 장은 5장까지지만, 고친 소식을 확인하는 동안에는 올라간 것과 함께 붙어 있다
  STUDENT_NEWS_POSTER("student-news", false, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(10), 10),
  BANNER_IMAGE("banner", true, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(5), 1),
  GAME_FOOD_IMAGE("game-food", true, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(5), 1),
  // 대상이 퀴즈가 아니라 만든 회원이라서 그 학생의 퀴즈와 방에 쓰는 사진이 모두 함께 붙는다
  QUIZ_IMAGE("quiz", false, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(5), 1000),
  SHOP_DEAL_IMAGE("shop-deal", true, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(5), 1),
  SHOP_REVIEW_IMAGE("shop-review", false, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(10), 5),
  GIFTICON_IMAGE("gifticon", false, EnumSet.of(FileType.JPG, FileType.PNG, FileType.WEBP), DataSize.ofMegabytes(10), 1),
  EXAM_MATERIAL("exam", false, EnumSet.of(FileType.PDF, FileType.JPG, FileType.PNG), DataSize.ofMegabytes(10), 5);

  private final String folder;
  private final boolean isPublic;
  private final Set<FileType> allowedTypes;
  private final DataSize maxSize;
  private final int maxCount;
}
