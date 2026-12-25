package com.twinfang.sejongcampus.club.application.controller;

import com.twinfang.sejongcampus.club.application.service.ClubRosterService.RosterFile;
import java.nio.charset.StandardCharsets;
import org.springframework.http.CacheControl;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Component;

/** 운영진과 관리자가 내려받는 명부 파일 */
@Component
public class RosterDownload {

  public ResponseEntity<String> respond(RosterFile file) {
    return ResponseEntity.ok()
        .contentType(new MediaType("text", "csv", StandardCharsets.UTF_8))
        .cacheControl(CacheControl.noStore())
        .header(HttpHeaders.CONTENT_DISPOSITION, ContentDisposition.attachment().filename(file.name(), StandardCharsets.UTF_8).build().toString())
        .body(file.content());
  }
}
