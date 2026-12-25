package com.twinfang.sejongcampus.todo.application.dto.response;

import com.twinfang.sejongcampus.ecampus.application.dto.response.EcampusTaskResponse;
import com.twinfang.sejongcampus.meet.infrastructure.repository.MeetRepository.ConfirmedMeet;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/** 내 하루. 할 일이 없는 분류도 준다. meets는 이 날로 정한 약속이고, 체크하는 일이 아니라서 날짜별 수에는 넣지 않는다 */
public record TodoDayResponse(LocalDate date, List<Category> categories, Deadlines deadlines, List<ConfirmedMeet> meets) {

  public record Category(UUID id, String name, int tone, boolean friendsVisible, List<Todo> todos) {
  }

  /** repeatDays가 비어 있으면 한 번만 하는 일이다 */
  public record Todo(UUID id, String content, List<DayOfWeek> repeatDays, boolean done, int cheerCount) {
  }

  /** 집현캠퍼스에서 이 날 마감하는 과제와 영상. connected는 연결했는지, shown은 보기로 했는지다 */
  public record Deadlines(boolean connected, boolean shown, List<EcampusTaskResponse> tasks) {
  }
}
