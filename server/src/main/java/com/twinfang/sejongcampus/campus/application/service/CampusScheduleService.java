package com.twinfang.sejongcampus.campus.application.service;

import com.twinfang.sejongcampus.campus.application.dto.response.CampusScheduleResponse;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import kr.suhsaechan.sejongpeia.publicdata.SejongPublicData;
import kr.suhsaechan.sejongpeia.publicdata.model.CalendarEvent;
import lombok.RequiredArgsConstructor;
import org.springframework.cache.annotation.Cacheable;
import org.springframework.stereotype.Service;
import org.springframework.web.util.HtmlUtils;

@Service
@RequiredArgsConstructor
public class CampusScheduleService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  // 웹은 지난 방학 시작과 개강을 보고 지금이 방학인지 정한다. 지난 달도 넘겨 볼 수 있어 1년 가까이 함께 준다
  private static final int PAST_MONTHS = 11;
  private static final int COMING_MONTHS = 12;

  private final SejongPublicData publicData;

  // 라이브러리는 학교에 연결하지 못해도 빈 목록을 주므로, 비어 있으면 다음에 다시 묻는다
  @Cacheable(cacheNames = "campus-schedules", unless = "#result.isEmpty()")
  public List<CampusScheduleResponse> getSchedules() {
    // 라이브러리가 기간마다 하루 동안 기억하므로 달이 바뀔 때만 기간을 바꾼다
    LocalDate month = LocalDate.now(SEOUL).withDayOfMonth(1);
    return publicData.calendar(month.minusMonths(PAST_MONTHS).toString(), month.plusMonths(COMING_MONTHS).minusDays(1).toString())
        .stream().map(CampusScheduleService::toResponse).toList();
  }

  private static CampusScheduleResponse toResponse(CalendarEvent event) {
    return new CampusScheduleResponse(HtmlUtils.htmlUnescape(event.getTitle()).strip(), event.getStartDate(), event.getEndDate());
  }
}
