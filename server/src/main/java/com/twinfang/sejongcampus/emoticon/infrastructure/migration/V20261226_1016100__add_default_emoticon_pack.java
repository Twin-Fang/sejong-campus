package com.twinfang.sejongcampus.emoticon.infrastructure.migration;

import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.storage.FileStorage;
import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.sql.Types;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.flywaydb.core.api.migration.BaseJavaMigration;
import org.flywaydb.core.api.migration.Context;
import org.springframework.core.io.ClassPathResource;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.jdbc.datasource.SingleConnectionDataSource;
import org.springframework.stereotype.Component;

// 모두가 처음부터 쓰는 묶음. 저장소에 그림도 넣어야 해서 SQL이 아니라 자바로 쓴다. 그 뒤로는 관리자가 다른 묶음처럼 고친다
@Component
@RequiredArgsConstructor
public class V20261226_1016100__add_default_emoticon_pack extends BaseJavaMigration {

  private static final List<Character> CHARACTERS = List.of(new Character("S", "S 친구"), new Character("E", "E 친구"),
      new Character("J", "J 친구"), new Character("O", "O 친구"), new Character("N", "N 친구"), new Character("G", "G 친구"),
      new Character("GATE", "정문 친구"));

  private final FileStorage fileStorage;

  private record Character(String resource, String name) {
  }

  @Override
  public void migrate(Context context) throws IOException {
    JdbcClient jdbcClient = JdbcClient.create(new SingleConnectionDataSource(context.getConnection(), true));
    UUID packId = jdbcClient.sql("""
            INSERT INTO emoticon_pack (id, name, summary, maker, status, default_pack, published_at, created_at, updated_at)
            VALUES (gen_random_uuid(), '세종캠퍼스 친구들', '세종캠퍼스의 일곱 캐릭터예요.', '세종캠퍼스', 'APPROVED', TRUE, now(), now(), now())
            RETURNING id""")
        .query(UUID.class)
        .single();
    for (int i = 0; i < CHARACTERS.size(); i++) {
      insert(jdbcClient, packId, CHARACTERS.get(i), i);
    }
  }

  private void insert(JdbcClient jdbcClient, UUID packId, Character character, int sortOrder) throws IOException {
    UUID emoticonId = jdbcClient.sql("""
            INSERT INTO emoticon (id, pack_id, name, sort_order, created_at, updated_at)
            VALUES (gen_random_uuid(), :packId, :name, :sortOrder, now(), now()) RETURNING id""")
        .param("packId", packId)
        .param("name", character.name())
        .param("sortOrder", sortOrder)
        .query(UUID.class)
        .single();
    Path temp = Files.createTempFile("emoticon-", ".webp");
    try {
      try (InputStream input = new ClassPathResource("emoticons/" + character.resource() + ".webp").getInputStream()) {
        Files.copy(input, temp, StandardCopyOption.REPLACE_EXISTING);
      }
      LocalDate today = LocalDate.now();
      String key = "public/%s/%d/%02d/%s.webp".formatted(FilePurpose.EMOTICON_IMAGE.getFolder(), today.getYear(), today.getMonthValue(),
          UUID.randomUUID());
      jdbcClient.sql("""
              INSERT INTO stored_file (id, purpose, storage_key, original_name, file_type, size_bytes, sha256, target_id, created_at, updated_at)
              VALUES (gen_random_uuid(), 'EMOTICON_IMAGE', :key, :fileName, 'WEBP', :size, encode(sha256(:content), 'hex'), :emoticonId, now(), now())""")
          .param("key", key)
          .param("fileName", character.resource() + ".webp")
          .param("size", Files.size(temp))
          .param("content", Files.readAllBytes(temp), Types.BINARY)
          .param("emoticonId", emoticonId)
          .update();
      fileStorage.save(key, temp);
    } finally {
      Files.deleteIfExists(temp);
    }
  }
}
