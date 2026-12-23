package com.twinfang.sejongcampus.notice.core;

import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import java.time.LocalDate;

/** 여러 게시판에 올라온 같은 공지는 이 값이 모두 같다 */
public record PostKey(String title, LocalDate publishedAt, LocalDate applyEnd, String opening) {

  // 게시판마다 띄어쓰기와 뒤에 붙는 첨부 파일 이름이 달라 본문은 공백을 뺀 앞부분만 견준다
  private static final int OPENING_LENGTH = 200;

  public static PostKey from(Notice notice) {
    String content = notice.getContent().replaceAll("\\s", "");
    return new PostKey(notice.getTitle().strip(), notice.getPublishedAt(), notice.getApplyEnd(),
        content.substring(0, Math.min(OPENING_LENGTH, content.length())));
  }
}
