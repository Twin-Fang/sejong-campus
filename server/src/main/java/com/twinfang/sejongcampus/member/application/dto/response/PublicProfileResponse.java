package com.twinfang.sejongcampus.member.application.dto.response;

import com.twinfang.sejongcampus.member.core.AdmissionYear;
import com.twinfang.sejongcampus.member.core.Avatar;
import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.member.core.Introduction;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import java.util.List;

// 다른 학생에게 보이는 값만 담는다. 전체 학번, 성적, 하고 싶은 일은 넣지 않는다
public record PublicProfileResponse(
    String name, String admissionYear, String major, List<String> interests, Introduction introduction,
    Avatar avatar, String photoUrl) {

  public static PublicProfileResponse of(Member member) {
    return new PublicProfileResponse(member.getName(), AdmissionYear.of(member.getStudentId()), member.getMajor(),
        member.getInterests().stream().map(Interest::getLabel).toList(), member.getIntroduction(), member.getAvatar(), member.getPhotoUrl());
  }
}
