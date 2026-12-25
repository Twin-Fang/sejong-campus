package com.twinfang.sejongcampus.ecampus.application.dto.response;

import java.util.List;

/**
 * courseNumber와 section이 모두 있어야 과목 채팅방(GET /api/course-chats)과 이어진다. 비교과는 둘 다 null이고,
 * 공동 분반에서 어느 분반인지 모르면 section만 null이다. 시간표에서 찾지 못하면 slots가 비어 있고 room이 null이다
 */
public record EcampusCourseResponse(long id, String name, String courseNumber, String section, boolean extracurricular, List<Slot> slots, String room,
    int newNoticeCount, int newMaterialCount, int todoCount, String url) {

  /** day는 월, 화처럼 한 글자이고 start와 end는 09:00 형식이다. 이어진 시간은 하나로 합친다 */
  public record Slot(String day, String start, String end) {
  }
}
