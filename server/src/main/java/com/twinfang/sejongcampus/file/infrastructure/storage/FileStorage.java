package com.twinfang.sejongcampus.file.infrastructure.storage;

import java.io.IOException;
import java.nio.file.Path;
import org.springframework.core.io.Resource;

/** 파일을 두는 곳. S3로 옮길 때 이 인터페이스의 구현만 바꾼다 */
public interface FileStorage {

  void save(String key, Path source) throws IOException;

  Resource load(String key);

  void delete(String key) throws IOException;
}
