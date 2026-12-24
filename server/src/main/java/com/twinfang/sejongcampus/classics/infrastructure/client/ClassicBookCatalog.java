package com.twinfang.sejongcampus.classics.infrastructure.client;

import java.io.IOException;
import java.io.InputStream;
import java.util.List;
import org.springframework.core.io.ClassPathResource;
import org.springframework.stereotype.Component;
import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.json.JsonMapper;

// 학교의 도서 안내에서 옮긴 제목과 저자(2026-12-24). 신청 화면의 책 목록에는 저자가 없고 띄어쓰기도 다르다
@Component
class ClassicBookCatalog {

  // name은 신청 화면이 쓰는 이름이다
  record Entry(String code, String name, String title, String author) {
  }

  private final List<Entry> entries;

  ClassicBookCatalog(JsonMapper jsonMapper) throws IOException {
    try (InputStream file = new ClassPathResource("classic-books.json").getInputStream()) {
      this.entries = jsonMapper.readValue(file, new TypeReference<>() {
      });
    }
  }

  // 학교가 새로 넣은 책은 저자 없이 학교의 이름으로 보여 준다
  Entry find(String code, String name) {
    return entries.stream().filter(it -> it.code().equals(code) && isSame(it.name(), name)).findFirst()
        .orElseGet(() -> new Entry(code, name, name, null));
  }

  String titleOf(String name) {
    return entries.stream().filter(it -> isSame(it.name(), name)).map(Entry::title).findFirst().orElse(name);
  }

  // 화면마다 띄어쓰기와 문장부호가 다르다
  static boolean isSame(String one, String other) {
    return normalize(one).equals(normalize(other));
  }

  private static String normalize(String name) {
    return name.replaceAll("[^\\p{L}\\p{N}]", "");
  }
}
