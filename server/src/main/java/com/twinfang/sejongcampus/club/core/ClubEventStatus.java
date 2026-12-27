package com.twinfang.sejongcampus.club.core;

/** 행사와 동아리의 사이. 여는 동아리이거나, 초대받아 아직 답하지 않았거나, 수락했거나, 거절하거나 빠졌다 */
public enum ClubEventStatus {
  HOST, PENDING, ACCEPTED, DECLINED;

  /** 이 동아리의 부원이 행사를 보고 답할 수 있는지 */
  public boolean isJoined() {
    return this == HOST || this == ACCEPTED;
  }
}
