package com.twinfang.sejongcampus.studentnews.application.service;

import com.twinfang.sejongcampus.club.application.service.ClubImages;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.studentnews.application.dto.response.MyStudentNewsResponse;
import com.twinfang.sejongcampus.studentnews.application.dto.response.StudentNewsResponse;
import com.twinfang.sejongcampus.studentnews.application.dto.response.StudentNewsResponse.Host;
import com.twinfang.sejongcampus.studentnews.infrastructure.repository.StudentNewsRepository.NewsRow;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 소식에 올린 이름과 동아리 로고를 붙인다 */
@Component
@RequiredArgsConstructor
class StudentNewsViews {

  private final ClubImages clubImages;

  List<StudentNewsResponse> toResponses(List<NewsRow> rows) {
    Map<UUID, FileResponse> logos = findLogos(rows);
    return rows.stream().map(row -> toResponse(row, logos)).toList();
  }

  List<MyStudentNewsResponse> toMine(List<NewsRow> rows) {
    Map<UUID, FileResponse> logos = findLogos(rows);
    return rows.stream().map(row -> new MyStudentNewsResponse(toResponse(row, logos), row.status(), row.reason(), row.edit())).toList();
  }

  private Map<UUID, FileResponse> findLogos(List<NewsRow> rows) {
    List<UUID> clubIds = rows.stream().map(NewsRow::clubId).filter(Objects::nonNull).distinct().toList();
    return clubIds.isEmpty() ? Map.of() : clubImages.find(FilePurpose.CLUB_LOGO, clubIds);
  }

  private StudentNewsResponse toResponse(NewsRow row, Map<UUID, FileResponse> logos) {
    FileResponse logo = row.clubId() == null ? null : logos.get(row.clubId());
    Host host = row.clubId() == null ? new Host(null, row.member())
        : new Host(new Host.Club(row.clubId(), row.clubName(), logo == null ? null : logo.url()), null);
    return StudentNewsResponse.of(row.id(), row.content(), host, row.saved(), row.mine(), row.reported());
  }
}
