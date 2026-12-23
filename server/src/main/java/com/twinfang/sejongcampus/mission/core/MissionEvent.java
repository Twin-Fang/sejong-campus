package com.twinfang.sejongcampus.mission.core;

import java.time.Instant;
import java.util.UUID;

public record MissionEvent(UUID id, String title, String description, EventMethod method, String url, String code,
    Instant startsAt, Instant endsAt, int reward, int claimLimit, boolean enabled) {

  public boolean isOpen(Instant now) {
    return enabled && !now.isBefore(startsAt) && now.isBefore(endsAt);
  }
}
