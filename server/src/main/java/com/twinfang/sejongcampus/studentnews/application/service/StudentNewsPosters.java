package com.twinfang.sejongcampus.studentnews.application.service;

import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsContent;
import com.twinfang.sejongcampus.studentnews.infrastructure.repository.StudentNewsRepository.NewsRow;
import java.util.UUID;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 올라간 포스터와 확인하고 있는 포스터를 함께 붙여 두고, 어느 것인지는 소식의 posterIds로 나눈다 */
@Component
@RequiredArgsConstructor
class StudentNewsPosters {

  private final FileService fileService;

  /** contents 어디에도 없는 포스터는 지운다. ownerId는 새 포스터를 올린 회원이고 관리자면 null이다 */
  void keep(UUID newsId, UUID ownerId, StudentNewsContent... contents) {
    fileService.replace(FilePurpose.STUDENT_NEWS_POSTER, newsId, ownerId,
        Stream.of(contents).flatMap(it -> it.posterIds().stream()).distinct().toList());
  }

  StoredFile get(NewsRow row, UUID posterId) {
    return fileService.getAttached(FilePurpose.STUDENT_NEWS_POSTER, row.id(), posterId);
  }
}
