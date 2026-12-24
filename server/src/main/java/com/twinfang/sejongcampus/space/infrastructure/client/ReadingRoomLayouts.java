package com.twinfang.sejongcampus.space.infrastructure.client;

import java.io.IOException;
import java.io.InputStream;
import java.util.List;
import java.util.Optional;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;
import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.json.JsonMapper;

// 학교 배치도를 브라우저로 열어 잰 좌석 위치(2026-12-25). 학교 화면은 표 여러 개를 겹쳐 그려서 HTML만으로는 위치를 알 수 없다
@Component
class ReadingRoomLayouts {

  // seats는 [번호, x, y]다
  record Layout(int id, String name, int width, int height, List<List<Integer>> seats) {
  }

  private final List<Layout> layouts;

  ReadingRoomLayouts(JsonMapper jsonMapper) throws IOException {
    try (InputStream file = new ClassPathResource("reading-rooms.json").getInputStream()) {
      this.layouts = jsonMapper.readValue(file, new TypeReference<>() {
      });
    }
  }

  Optional<Layout> find(int id) {
    return layouts.stream().filter(it -> it.id() == id).findFirst();
  }
}
