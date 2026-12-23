package com.twinfang.sejongcampus.file.application.dto.response;

import com.twinfang.sejongcampus.file.core.FileType;
import java.util.UUID;

/** url은 누구나 보는 용도의 파일에만 있다. 나머지는 null이고 권한을 확인하는 주소로 받는다 */
public record FileResponse(UUID id, String originalName, FileType fileType, String contentType, long sizeBytes, String url) {

}
