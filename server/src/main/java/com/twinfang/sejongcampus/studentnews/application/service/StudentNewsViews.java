package com.twinfang.sejongcampus.studentnews.application.service;

import com.twinfang.sejongcampus.club.application.service.ClubImages;
import com.twinfang.sejongcampus.feed.application.dto.response.UploaderResponse;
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

/** 소식에 올린 이름과 동아리나 단체의 로고를 붙인다 */
@Component
@RequiredArgsConstructor
class StudentNewsViews {

  private final ClubImages clubImages;

  List<StudentNewsResponse> toResponses(List<NewsRow> rows) {
    Map<UUID, FileResponse> logos = findLogos(rows);
    return rows.stream().map(row -> toResponse(row, logos)).toList();
  }

  /** 단체의 소식이면 실제로 올린 학생을 붙인다. 그 단체를 맡은 학생과 관리자에게만 준다. viewerId는 관리자가 볼 때 null이다 */
  List<MyStudentNewsResponse> toMine(List<NewsRow> rows, UUID viewerId) {
    Map<UUID, FileResponse> logos = findLogos(rows);
    return rows.stream().map(row -> new MyStudentNewsResponse(toResponse(row, logos), row.status(), row.reason(), row.edit(), toUploader(row, viewerId))).toList();
  }

  private UploaderResponse toUploader(NewsRow row, UUID viewerId) {
    return row.groupId() == null || row.applicant() == null ? null
        : new UploaderResponse(row.applicant().name(), row.applicant().memberId().equals(viewerId));
  }

  private Map<UUID, FileResponse> findLogos(List<NewsRow> rows) {
    List<UUID> hostIds = rows.stream().map(this::hostId).filter(Objects::nonNull).distinct().toList();
    return hostIds.isEmpty() ? Map.of() : clubImages.find(FilePurpose.CLUB_LOGO, hostIds);
  }

  private StudentNewsResponse toResponse(NewsRow row, Map<UUID, FileResponse> logos) {
    FileResponse logo = hostId(row) == null ? null : logos.get(hostId(row));
    return StudentNewsResponse.of(row.id(), row.content(), toHost(row, logo == null ? null : logo.url()), row.saved(), row.mine(), row.reported());
  }

  private Host toHost(NewsRow row, String logoUrl) {
    if (row.groupId() != null) {
      return new Host(null, new Host.Group(row.groupId(), row.groupName(), row.groupKind().getLabel(), logoUrl), null);
    }
    return row.clubId() == null ? new Host(null, null, row.member()) : new Host(new Host.Club(row.clubId(), row.clubName(), logoUrl), null, null);
  }

  /** 로고가 있는 동아리나 단체 */
  private UUID hostId(NewsRow row) {
    return row.groupId() == null ? row.clubId() : row.groupId();
  }
}
