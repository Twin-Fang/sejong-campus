package com.twinfang.sejongcampus.file.application.controller;

import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import java.nio.charset.StandardCharsets;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
public class FileDownload {

  private final FileService fileService;

  /** 볼 수 있는지가 바뀌는 사진. 기기에 남은 사진도 매번 서버에 물은 뒤에 보여 주고, 그대로면 304라 다시 받지 않는다. 원래 파일 이름에는 올린 학생의 이름이 들어 있을 수 있어 뺀다 */
  public ResponseEntity<Resource> respondRechecked(StoredFile file) {
    return respondUnnamed(file, CacheControl.noCache().cachePrivate());
  }

  /** 원래 파일 이름을 빼고 준다 */
  public ResponseEntity<Resource> respondUnnamed(StoredFile file, CacheControl cacheControl) {
    return ResponseEntity.ok()
        .contentType(MediaType.parseMediaType(file.getFileType().getContentType()))
        .cacheControl(cacheControl)
        .eTag(file.getId().toString())
        .body(fileService.load(file));
  }

  public ResponseEntity<Resource> respond(StoredFile file, CacheControl cacheControl) {
    return respond(file, fileService.load(file), cacheControl);
  }

  // 문서는 브라우저가 바로 열지 않고 원래 이름으로 내려받게 한다
  public ResponseEntity<Resource> respond(StoredFile file, Resource content, CacheControl cacheControl) {
    ContentDisposition disposition = (file.getFileType().isImage() ? ContentDisposition.inline() : ContentDisposition.attachment())
        .filename(file.getOriginalName(), StandardCharsets.UTF_8).build();
    return ResponseEntity.ok()
        .contentType(MediaType.parseMediaType(file.getFileType().getContentType()))
        .cacheControl(cacheControl)
        .header(HttpHeaders.CONTENT_DISPOSITION, disposition.toString())
        .body(content);
  }
}
