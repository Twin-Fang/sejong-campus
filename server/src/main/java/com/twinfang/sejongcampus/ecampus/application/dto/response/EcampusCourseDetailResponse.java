package com.twinfang.sejongcampus.ecampus.application.dto.response;

import com.twinfang.sejongcampus.ecampus.core.CourseInfo;
import java.util.List;

/** todos는 끝내지 않은 것을 마감이 가까운 순서로 먼저 주고, 끝냈거나 지난 것을 최근 순서로 뒤에 준다. notices와 materials는 새것부터 5개다 */
public record EcampusCourseDetailResponse(EcampusCourseResponse course, List<CourseInfo> hiddenInfo, List<EcampusTaskResponse> todos,
    List<EcampusPostResponse> notices, long noticeCount, List<EcampusPostResponse> materials, long materialCount) {
}
