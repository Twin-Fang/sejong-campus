package com.twinfang.sejongcampus.exam.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;

/** 이미 있는 족보라 막았다. 막은 기록은 남아야 해서 이 예외에는 되돌리지 않는다 */
class ExamReuploadException extends CustomException {

  ExamReuploadException() {
    super(ErrorCode.EXAM_ALREADY_UPLOADED);
  }
}
