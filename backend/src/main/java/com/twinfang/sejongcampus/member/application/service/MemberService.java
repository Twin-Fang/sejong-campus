package com.twinfang.sejongcampus.member.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class MemberService {

  private final MemberRepository memberRepository;

  @Transactional
  public Member saveProfile(String studentId, String name, String department, String grade) {
    Member member = memberRepository.findByStudentId(studentId).orElseGet(() -> new Member(studentId));
    member.updateProfile(name, department, grade);
    return memberRepository.save(member);
  }

  // 토큰은 유효하지만 회원이 없으면 다시 로그인해야 하므로 401로 응답한다
  @Transactional(readOnly = true)
  public Member getMember(UUID memberId) {
    return memberRepository.findById(memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.UNAUTHORIZED));
  }

  @Transactional
  public Member updateInterests(UUID memberId, List<String> interests) {
    Member member = getMember(memberId);
    member.updateInterests(interests);
    return member;
  }
}
