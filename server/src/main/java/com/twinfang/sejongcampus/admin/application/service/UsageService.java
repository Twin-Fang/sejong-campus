package com.twinfang.sejongcampus.admin.application.service;

import com.twinfang.sejongcampus.admin.application.dto.response.UsageResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.UsageResponse.Usage;
import com.twinfang.sejongcampus.admin.infrastructure.repository.UsageRepository;
import com.twinfang.sejongcampus.admin.infrastructure.repository.UsageRepository.Count;
import com.twinfang.sejongcampus.market.infrastructure.repository.AdminMarketRepository;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class UsageService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final UsageRepository usageRepository;
  private final AdminMarketRepository adminMarketRepository;

  /** 오늘까지 days일 동안과 바로 앞의 days일을 센다 */
  public UsageResponse getUsage(int days) {
    LocalDate end = LocalDate.now(SEOUL).plusDays(1);
    LocalDate from = end.minusDays(days);
    List<LocalDate> dates = from.datesUntil(end).toList();
    Map<String, Usage> counts = usageRepository.count(from.minusDays(days), from, end).stream()
        .collect(Collectors.groupingBy(Count::name, Collectors.collectingAndThen(Collectors.toList(), found -> toUsage(dates, found))));
    return new UsageResponse(dates, counts, adminMarketRepository.countFinished());
  }

  private Usage toUsage(List<LocalDate> dates, List<Count> found) {
    Map<LocalDate, Long> daily = found.stream().filter(count -> count.day() != null).collect(Collectors.toMap(Count::day, Count::count));
    return new Usage(total(found, true), total(found, false), dates.stream().map(date -> daily.getOrDefault(date, 0L)).toList());
  }

  private long total(List<Count> found, boolean recent) {
    return found.stream().filter(count -> count.day() == null && count.recent() == recent).mapToLong(Count::count).sum();
  }
}
