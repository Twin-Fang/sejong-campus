package com.twinfang.sejongcampus.admin.core;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

@Getter
@RequiredArgsConstructor
public enum LogSource {
  BACKEND("backend"), WORKER("worker"), FRONTEND("frontend");

  private final String directory;
}
