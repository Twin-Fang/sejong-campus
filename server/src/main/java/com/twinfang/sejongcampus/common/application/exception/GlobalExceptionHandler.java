package com.twinfang.sejongcampus.common.application.exception;

import jakarta.validation.ConstraintViolation;
import jakarta.validation.ConstraintViolationException;
import java.util.Arrays;
import java.util.Objects;
import java.util.Optional;
import java.util.stream.Stream;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.MessageSourceResolvable;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.http.converter.HttpMessageNotWritableException;
import org.springframework.validation.FieldError;
import org.springframework.web.HttpMediaTypeNotAcceptableException;
import org.springframework.web.HttpMediaTypeNotSupportedException;
import org.springframework.web.HttpRequestMethodNotSupportedException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.MissingServletRequestParameterException;
import org.springframework.web.bind.ServletRequestBindingException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.context.request.async.AsyncRequestNotUsableException;
import org.springframework.web.method.annotation.HandlerMethodValidationException;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;
import org.springframework.web.multipart.MaxUploadSizeExceededException;
import org.springframework.web.multipart.support.MissingServletRequestPartException;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.web.servlet.resource.NoResourceFoundException;

// ResponseEntityExceptionHandler를 상속하면 ProblemDetail 본문이 나가므로 ErrorResponse로 통일하려고 직접 매핑한다
@Slf4j
@RestControllerAdvice
public class GlobalExceptionHandler {

  @ExceptionHandler(CustomException.class)
  public ResponseEntity<ErrorResponse> handleCustomException(CustomException e) {
    ErrorCode errorCode = e.getErrorCode();
    if (errorCode.getHttpStatus().is5xxServerError()) {
      log.error("서버 오류 예외: {}", errorCode, e);
    } else {
      // 학교가 보낸 거절 사유에는 함께 쓰는 학생의 학번이나 이름이 있을 수 있다
      log.warn("요청 처리 실패: {} - {}", errorCode, errorCode == ErrorCode.SPACE_REJECTED ? errorCode.getMessage() : e.getMessage());
    }
    return toResponse(ErrorResponse.of(errorCode, e.getMessage()), errorCode);
  }

  // 서버가 받는 한도를 넘어 컨트롤러까지 오지 못한 파일이다
  @ExceptionHandler(MaxUploadSizeExceededException.class)
  public ResponseEntity<ErrorResponse> handleMaxUploadSize(MaxUploadSizeExceededException e) {
    return toResponse(ErrorResponse.of(ErrorCode.FILE_TOO_LARGE), ErrorCode.FILE_TOO_LARGE);
  }

  @ExceptionHandler(MethodArgumentNotValidException.class)
  public ResponseEntity<ErrorResponse> handleMethodArgumentNotValid(MethodArgumentNotValidException e) {
    String message = Optional.ofNullable(e.getBindingResult().getFieldError())
        .map(FieldError::getDefaultMessage)
        .orElse(ErrorCode.INVALID_REQUEST.getMessage());
    return invalidRequest(message);
  }

  @ExceptionHandler(HandlerMethodValidationException.class)
  public ResponseEntity<ErrorResponse> handleHandlerMethodValidation(HandlerMethodValidationException e) {
    String message = e.getAllErrors().stream()
        .map(MessageSourceResolvable::getDefaultMessage)
        .filter(Objects::nonNull)
        .findFirst()
        .orElse(ErrorCode.INVALID_REQUEST.getMessage());
    return invalidRequest(message);
  }

  @ExceptionHandler(ConstraintViolationException.class)
  public ResponseEntity<ErrorResponse> handleConstraintViolation(ConstraintViolationException e) {
    String message = e.getConstraintViolations().stream()
        .map(ConstraintViolation::getMessage)
        .filter(Objects::nonNull)
        .findFirst()
        .orElse(ErrorCode.INVALID_REQUEST.getMessage());
    return invalidRequest(message);
  }

  @ExceptionHandler({MissingServletRequestParameterException.class, MissingServletRequestPartException.class, MethodArgumentTypeMismatchException.class})
  public ResponseEntity<ErrorResponse> handleInvalidParameter(Exception e) {
    log.warn("요청 파라미터 오류: {}", e.getMessage());
    return toResponse(ErrorResponse.of(ErrorCode.INVALID_REQUEST), ErrorCode.INVALID_REQUEST);
  }

  @ExceptionHandler(HttpMessageNotReadableException.class)
  public ResponseEntity<ErrorResponse> handleMalformedBody(HttpMessageNotReadableException e) {
    // 파싱 오류 메시지에는 본문 조각(비밀번호 등)이 섞일 수 있어 남기지 않는다
    log.warn("요청 본문 파싱 실패");
    return toResponse(ErrorResponse.of(ErrorCode.MALFORMED_REQUEST_BODY), ErrorCode.MALFORMED_REQUEST_BODY);
  }

  @ExceptionHandler(NoResourceFoundException.class)
  public ResponseEntity<ErrorResponse> handleNoResource(NoResourceFoundException e) {
    return toResponse(ErrorResponse.of(ErrorCode.RESOURCE_NOT_FOUND), ErrorCode.RESOURCE_NOT_FOUND);
  }

  @ExceptionHandler(HttpRequestMethodNotSupportedException.class)
  public ResponseEntity<ErrorResponse> handleMethodNotSupported(HttpRequestMethodNotSupportedException e) {
    ResponseEntity.BodyBuilder builder = ResponseEntity.status(ErrorCode.METHOD_NOT_ALLOWED.getHttpStatus());
    if (e.getSupportedHttpMethods() != null && !e.getSupportedHttpMethods().isEmpty()) {
      HttpHeaders headers = new HttpHeaders();
      headers.setAllow(e.getSupportedHttpMethods());
      builder.headers(headers);
    }
    return builder.body(ErrorResponse.of(ErrorCode.METHOD_NOT_ALLOWED));
  }

  @ExceptionHandler(HttpMediaTypeNotSupportedException.class)
  public ResponseEntity<ErrorResponse> handleMediaTypeNotSupported(HttpMediaTypeNotSupportedException e) {
    return toResponse(ErrorResponse.of(ErrorCode.UNSUPPORTED_MEDIA_TYPE), ErrorCode.UNSUPPORTED_MEDIA_TYPE);
  }

  @ExceptionHandler(HttpMediaTypeNotAcceptableException.class)
  public ResponseEntity<ErrorResponse> handleNotAcceptable(HttpMediaTypeNotAcceptableException e) {
    return toResponse(ErrorResponse.of(ErrorCode.NOT_ACCEPTABLE), ErrorCode.NOT_ACCEPTABLE);
  }

  @ExceptionHandler(ServletRequestBindingException.class)
  public ResponseEntity<ErrorResponse> handleBindingError(ServletRequestBindingException e) {
    log.warn("요청 바인딩 오류: {}", e.getMessage());
    return toResponse(ErrorResponse.of(ErrorCode.INVALID_REQUEST), ErrorCode.INVALID_REQUEST);
  }

  // 던진 쪽이 정한 상태 코드를 유지하되, 본문은 예외 사유 대신 고정 메시지를 쓴다
  @ExceptionHandler(ResponseStatusException.class)
  public ResponseEntity<ErrorResponse> handleResponseStatus(ResponseStatusException e) {
    HttpStatusCode status = e.getStatusCode();
    ErrorCode errorCode = errorCodeFor(status);
    if (status.is5xxServerError()) {
      log.error("서버 오류 상태 예외: {}", status, e);
    } else {
      log.warn("요청 처리 실패: {} - {}", status, e.getReason());
    }
    return ResponseEntity.status(status).body(ErrorResponse.of(errorCode));
  }

  // 화면을 옮겨 연결이 끊기면 응답을 쓰다가 난다. 받을 사람이 없어 응답도 오류 로그도 남기지 않는다
  @ExceptionHandler(AsyncRequestNotUsableException.class)
  public void handleDisconnected() {
  }

  // JSON을 쓰다가 끊기면 이 예외로 감싸서 온다
  @ExceptionHandler(HttpMessageNotWritableException.class)
  public ResponseEntity<ErrorResponse> handleNotWritable(HttpMessageNotWritableException e) {
    boolean disconnected = Stream.<Throwable>iterate(e, Objects::nonNull, Throwable::getCause)
        .anyMatch(AsyncRequestNotUsableException.class::isInstance);
    return disconnected ? null : handleUnexpected(e);
  }

  // 내부 메시지가 응답으로 새지 않도록 원인은 로그에만 남기고 응답은 고정 메시지를 쓴다
  @ExceptionHandler(Exception.class)
  public ResponseEntity<ErrorResponse> handleUnexpected(Exception e) {
    log.error("처리되지 않은 예외", e);
    return toResponse(ErrorResponse.of(ErrorCode.INTERNAL_SERVER_ERROR), ErrorCode.INTERNAL_SERVER_ERROR);
  }

  private ErrorCode errorCodeFor(HttpStatusCode status) {
    return Arrays.stream(ErrorCode.values())
        .filter(errorCode -> errorCode.getHttpStatus().value() == status.value())
        .findFirst()
        .orElse(status.is5xxServerError() ? ErrorCode.INTERNAL_SERVER_ERROR : ErrorCode.INVALID_REQUEST);
  }

  private ResponseEntity<ErrorResponse> invalidRequest(String message) {
    log.warn("요청 검증 실패: {}", message);
    return toResponse(ErrorResponse.of(ErrorCode.INVALID_REQUEST, message), ErrorCode.INVALID_REQUEST);
  }

  private ResponseEntity<ErrorResponse> toResponse(ErrorResponse body, ErrorCode errorCode) {
    return ResponseEntity.status(errorCode.getHttpStatus()).body(body);
  }
}
