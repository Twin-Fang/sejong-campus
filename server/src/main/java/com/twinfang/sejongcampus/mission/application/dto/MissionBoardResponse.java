package com.twinfang.sejongcampus.mission.application.dto;

import com.twinfang.sejongcampus.mission.core.MissionState;
import java.util.List;

public record MissionBoardResponse(int balance, int claimable, Streak streak, List<MissionResponse> daily,
    List<MissionResponse> once, List<MissionResponse> events) {

  // cycleDay는 30일 주기 안의 날이다
  public record Streak(int days, int cycleDay, List<Milestone> milestones) {
  }

  public record Milestone(String id, int day, int amount, MissionState state) {
  }
}
