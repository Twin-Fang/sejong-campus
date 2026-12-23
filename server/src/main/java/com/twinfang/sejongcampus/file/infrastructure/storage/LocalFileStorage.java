package com.twinfang.sejongcampus.file.infrastructure.storage;

import com.twinfang.sejongcampus.file.infrastructure.properties.FileProperties;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import org.springframework.core.io.FileSystemResource;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Component;

@Component
public class LocalFileStorage implements FileStorage {

  private final Path root;

  public LocalFileStorage(FileProperties properties) throws IOException {
    this.root = Files.createDirectories(properties.rootDir().toAbsolutePath().normalize());
  }

  @Override
  public void save(String key, Path source) throws IOException {
    Path target = resolve(key);
    Files.createDirectories(target.getParent());
    Files.copy(source, target);
  }

  @Override
  public Resource load(String key) {
    return new FileSystemResource(resolve(key));
  }

  @Override
  public void delete(String key) throws IOException {
    Files.deleteIfExists(resolve(key));
  }

  private Path resolve(String key) {
    Path path = root.resolve(key).normalize();
    if (!path.startsWith(root)) {
      throw new IllegalArgumentException("저장 폴더 밖의 경로입니다: " + key);
    }
    return path;
  }
}
