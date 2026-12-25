package com.twinfang.sejongcampus.inquiry.application.service;

import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.file.application.service.FileService;
import com.twinfang.sejongcampus.file.core.FilePurpose;
import com.twinfang.sejongcampus.file.infrastructure.entity.StoredFile;
import com.twinfang.sejongcampus.inquiry.application.dto.response.InquiryResponse;
import com.twinfang.sejongcampus.inquiry.infrastructure.entity.Inquiry;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
class InquiryImages {

  private final FileService fileService;

  List<InquiryResponse> withImages(List<Inquiry> inquiries) {
    Map<UUID, List<FileResponse>> images = fileService.findByTargets(FilePurpose.INQUIRY_IMAGE, inquiries.stream().map(Inquiry::getId).toList());
    return inquiries.stream().map(inquiry -> InquiryResponse.of(inquiry, images.getOrDefault(inquiry.getId(), List.of()))).toList();
  }

  InquiryResponse withImages(Inquiry inquiry) {
    return withImages(List.of(inquiry)).getFirst();
  }

  void attach(Inquiry inquiry, List<UUID> fileIds) {
    fileService.replace(FilePurpose.INQUIRY_IMAGE, inquiry.getId(), inquiry.getMemberId(), fileIds);
  }

  StoredFile get(UUID inquiryId, UUID fileId) {
    return fileService.getAttached(FilePurpose.INQUIRY_IMAGE, inquiryId, fileId);
  }
}
