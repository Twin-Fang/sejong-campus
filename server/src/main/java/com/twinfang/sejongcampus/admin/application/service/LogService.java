package com.twinfang.sejongcampus.admin.application.service;

import com.twinfang.sejongcampus.admin.application.dto.response.LogContentResponse;
import com.twinfang.sejongcampus.admin.application.dto.response.LogFileResponse;
import com.twinfang.sejongcampus.admin.core.LogSource;
import com.twinfang.sejongcampus.admin.infrastructure.properties.LogProperties;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import java.io.IOException;
import java.io.RandomAccessFile;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;
import java.util.Comparator;
import java.util.List;
import java.util.Optional;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

@Service
@RequiredArgsConstructor
public class LogService {

  private static final DateTimeFormatter FILE_PATH = DateTimeFormatter.ofPattern("yyyy/MM/dd'.log'");
  private static final int DATE_DEPTH = 3;
  private static final int VIEW_BYTES = 512 * 1024;

  private final LogProperties logProperties;

  public List<LogFileResponse> getFiles(LogSource source) throws IOException {
    Path directory = directory(source);
    if (!Files.isDirectory(directory)) {
      return List.of();
    }
    try (Stream<Path> paths = Files.walk(directory, DATE_DEPTH)) {
      return paths.filter(Files::isRegularFile)
          .flatMap(path -> dateOf(directory.relativize(path)).stream()
              .map(date -> new LogFileResponse(date, path.toFile().length())))
          .sorted(Comparator.comparing(LogFileResponse::date).reversed())
          .toList();
    }
  }

  public Path getFile(LogSource source, LocalDate date) {
    Path file = directory(source).resolve(FILE_PATH.format(date));
    if (!Files.isRegularFile(file)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    return file;
  }

  public LogContentResponse getContent(LogSource source, LocalDate date) throws IOException {
    try (RandomAccessFile file = new RandomAccessFile(getFile(source, date).toFile(), "r")) {
      long start = Math.max(0, file.length() - VIEW_BYTES);
      byte[] bytes = new byte[(int) (file.length() - start)];
      file.seek(start);
      file.readFully(bytes);
      String text = new String(bytes, StandardCharsets.UTF_8);
      // 중간부터 읽으면 첫 줄은 잘려 있다
      return new LogContentResponse(start > 0 ? text.substring(text.indexOf('\n') + 1) : text, start > 0);
    }
  }

  private Path directory(LogSource source) {
    return logProperties.rootDir().resolve(source.getDirectory());
  }

  // NAS가 만드는 파일처럼 날짜가 아닌 것은 건너뛴다
  private Optional<LocalDate> dateOf(Path relativePath) {
    try {
      return Optional.of(LocalDate.parse(relativePath.toString(), FILE_PATH));
    } catch (DateTimeParseException e) {
      return Optional.empty();
    }
  }
}
