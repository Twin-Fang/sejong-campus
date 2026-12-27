package com.twinfang.sejongcampus.event.core;

import java.security.SecureRandom;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import org.springframework.stereotype.Component;

@Component
class LotteryMethod implements EntryMethod {

  private final SecureRandom random = new SecureRandom();

  @Override
  public String code() {
    return "LOTTERY";
  }

  @Override
  public String label() {
    return "추첨";
  }

  @Override
  public boolean immediate() {
    return false;
  }

  @Override
  public <T> List<T> arrange(List<T> entries) {
    List<T> shuffled = new ArrayList<>(entries);
    Collections.shuffle(shuffled, random);
    return List.copyOf(shuffled);
  }
}
