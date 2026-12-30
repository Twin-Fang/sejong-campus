package com.twinfang.sejongcampus.club.core;

/** 부원을 뽑는 방식 */
public enum RecruitProcess {
  /** 서류만 보고 바로 최종 결과를 보낸다 */
  DOCUMENT,
  /** 서류에 합격한 학생만 면접한다 */
  DOCUMENT_INTERVIEW,
  /** 지원한 학생을 모두 면접한다 */
  INTERVIEW
}
