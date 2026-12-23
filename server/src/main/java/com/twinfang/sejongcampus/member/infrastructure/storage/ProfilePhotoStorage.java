package com.twinfang.sejongcampus.member.infrastructure.storage;

import com.twinfang.sejongcampus.file.infrastructure.properties.FileProperties;
import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.Resource;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;

// 회원마다 {회원 ID}.webp 하나만 둔다. 바꾸면 덮어써서 기록이나 옛 파일을 따로 관리하지 않는다
@Component
@RequiredArgsConstructor
public class ProfilePhotoStorage {

  public static final MediaType MEDIA_TYPE = MediaType.parseMediaType("image/webp");

  private final FileProperties fileProperties;

  // 쓰는 도중의 파일이 보이지 않게 다 쓴 뒤에 바꿔 넣는다
  public void save(UUID memberId, byte[] photo) {
    try {
      Files.createDirectories(directory());
      Path temporary = Files.createTempFile(directory(), memberId.toString(), ".tmp");
      try {
        Files.write(temporary, photo);
        Files.move(temporary, path(memberId), StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE);
      } finally {
        Files.deleteIfExists(temporary);
      }
    } catch (IOException e) {
      throw new UncheckedIOException(e);
    }
  }

  public Optional<Resource> find(UUID memberId) {
    return Optional.<Resource>of(new FileSystemResource(path(memberId))).filter(Resource::exists);
  }

  // 사진을 바꾸면 주소도 달라져서 브라우저가 옛 사진을 보여 주지 않는다. 사진이 없으면 null이다
  public String url(UUID memberId) {
    long modifiedAt = path(memberId).toFile().lastModified();
    return modifiedAt == 0 ? null : "/api/members/" + memberId + "/photo?v=" + modifiedAt;
  }

  public void delete(UUID memberId) {
    try {
      Files.deleteIfExists(path(memberId));
    } catch (IOException e) {
      throw new UncheckedIOException(e);
    }
  }

  private Path directory() {
    return fileProperties.rootDir().resolve("private/profile");
  }

  private Path path(UUID memberId) {
    return directory().resolve(memberId + ".webp");
  }
}
