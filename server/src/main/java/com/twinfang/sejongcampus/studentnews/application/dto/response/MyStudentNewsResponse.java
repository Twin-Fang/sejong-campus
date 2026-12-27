package com.twinfang.sejongcampus.studentnews.application.dto.response;

import com.twinfang.sejongcampus.feed.application.dto.response.UploaderResponse;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsContent;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsStatus;

/** reason은 돌려보내거나 내린 까닭이다. HIDDEN인데 비어 있으면 올린 사람이 내린 것이다. edit은 올라간 소식을 고쳤을 때만 있다. uploader는 단체의 소식일 때만 있다 */
public record MyStudentNewsResponse(StudentNewsResponse news, StudentNewsStatus status, String reason, Edit edit, UploaderResponse uploader) {

  /** reason이 비어 있으면 확인하고 있는 것이고, 있으면 돌려보낸 것이다 */
  public record Edit(StudentNewsContent content, String reason) {

  }
}
