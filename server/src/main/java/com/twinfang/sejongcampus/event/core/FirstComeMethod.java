package com.twinfang.sejongcampus.event.core;

import java.util.List;
import org.springframework.stereotype.Component;

@Component
class FirstComeMethod implements EntryMethod {

  @Override
  public String code() {
    return "FIRST_COME";
  }

  @Override
  public String label() {
    return "선착순";
  }

  @Override
  public boolean immediate() {
    return true;
  }

  @Override
  public <T> List<T> arrange(List<T> entries) {
    return entries;
  }
}
