package com.twinfang.sejongcampus.classroom.application.service;

import com.twinfang.sejongcampus.classroom.core.Reservation;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.UncheckedIOException;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.List;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.pdmodel.PDPage;
import org.apache.pdfbox.pdmodel.PDPageContentStream;
import org.apache.pdfbox.pdmodel.common.PDRectangle;
import org.apache.pdfbox.pdmodel.font.PDFont;
import org.apache.pdfbox.pdmodel.font.PDType0Font;
import org.springframework.stereotype.Component;

/** 학교의 종이 사용허가서와 같은 양식에 예약을 채운 A4 한 장. 치수는 모두 mm이고 종이 양식을 재서 옮겼다 */
@Component
public class PermitPdfMaker {

  private static final float POINTS_PER_MM = 72 / 25.4f;
  private static final float LINE_HEIGHT = 1.3f;
  // 글자의 가운데가 밑줄에서 떨어진 정도. 글자 크기에 곱한다
  private static final float MIDDLE = 0.34f;

  private static final float LEFT = 30;
  private static final float TOP = 35;
  private static final float[] COLUMNS = {LEFT, 49, 69, 113, 134, 180};
  private static final float RIGHT = COLUMNS[5];
  private static final float ROW = 13.2f;
  private static final float ROWS_TOP = TOP + 18;
  private static final float STATEMENT_TOP = ROWS_TOP + ROW * 9;
  private static final float OFFICE_TOP = STATEMENT_TOP + 77.5f;
  private static final float BOTTOM = OFFICE_TOP + 13;

  private static final float LABEL = 10.5f;
  private static final float SMALL = 7.5f;
  private static final float VALUE = 11;
  private static final float SMALLEST_VALUE = 6;
  private static final float BODY = 12.5f;

  public byte[] make(Reservation reservation, LocalDate writtenOn) {
    try (PDDocument document = new PDDocument(); ByteArrayOutputStream output = new ByteArrayOutputStream()) {
      PDPage page = new PDPage(PDRectangle.A4);
      document.addPage(page);
      document.getDocumentInformation().setTitle("사용허가서");
      PDFont gothic = loadFont(document, "NanumGothic-Regular.ttf");
      PDFont title = loadFont(document, "NanumMyeongjo-Bold.ttf");
      try (PDPageContentStream content = new PDPageContentStream(document, page)) {
        Sheet sheet = new Sheet(content, gothic);
        drawLines(sheet);
        drawForm(sheet, title, writtenOn);
        fill(sheet, reservation);
      }
      document.save(output);
      return output.toByteArray();
    } catch (IOException e) {
      throw new UncheckedIOException("사용허가서를 만들지 못했습니다", e);
    }
  }

  private static PDFont loadFont(PDDocument document, String name) throws IOException {
    try (InputStream font = PermitPdfMaker.class.getResourceAsStream("/permit/" + name)) {
      return PDType0Font.load(document, font);
    }
  }

  private static float rowTop(int row) {
    return ROWS_TOP + ROW * row;
  }

  private static void drawLines(Sheet sheet) throws IOException {
    sheet.line(LEFT, TOP, RIGHT, TOP);
    for (int row = 0; row <= 9; row++) {
      // 시설물 사용 신청인 칸은 세 줄을 합쳤다
      sheet.line(row == 1 || row == 2 ? COLUMNS[1] : LEFT, rowTop(row), RIGHT, rowTop(row));
    }
    sheet.line(LEFT, OFFICE_TOP, RIGHT, OFFICE_TOP);
    sheet.line(LEFT, BOTTOM, RIGHT, BOTTOM);
    sheet.line(LEFT, TOP, LEFT, BOTTOM);
    sheet.line(RIGHT, TOP, RIGHT, BOTTOM);
    sheet.line(COLUMNS[1], rowTop(0), COLUMNS[1], STATEMENT_TOP);
    sheet.line(COLUMNS[2], rowTop(0), COLUMNS[2], rowTop(3));
    for (int column = 3; column <= 4; column++) {
      sheet.line(COLUMNS[column], rowTop(0), COLUMNS[column], rowTop(3));
      sheet.line(COLUMNS[column], rowTop(4), COLUMNS[column], rowTop(5));
    }
  }

  private static void drawForm(Sheet sheet, PDFont title, LocalDate writtenOn) throws IOException {
    float center = (LEFT + RIGHT) / 2;
    String name = "사용허가서";
    for (int i = 0; i < name.length(); i++) {
      sheet.center(title, 28, name.substring(i, i + 1), center + (i - 2) * 12.3f, TOP + 9);
    }

    float applicant = (COLUMNS[0] + COLUMNS[1]) / 2;
    float applicantMiddle = rowTop(1) + ROW / 2;
    sheet.center(LABEL, "시설물", applicant, applicantMiddle - 4.3f);
    sheet.center(LABEL, "사용", applicant, applicantMiddle);
    sheet.center(LABEL, "신청인", applicant, applicantMiddle + 4.3f);

    label(sheet, 1, 0, "구분", "(학생/직원)");
    label(sheet, 3, 0, "소속", "(학과/부서)");
    label(sheet, 1, 1, "성명", null);
    label(sheet, 3, 1, "학번(직번)", null);
    label(sheet, 1, 2, "연락처", null);
    label(sheet, 3, 2, "소속단체명", "(학생회/동아리)");
    label(sheet, 0, 3, "내용", null);
    label(sheet, 0, 4, "신청번호", null);
    label(sheet, 3, 4, "참가인원", null);
    label(sheet, 0, 5, "신청장소", null);
    label(sheet, 0, 6, "사용기간", null);
    label(sheet, 0, 7, "요청사항", null);
    label(sheet, 0, 8, "메모", null);

    sheet.left(9.5f, "※ 시설물 사용자는 본교 시설물 사용 수칙을 준수해야 함.", LEFT + 2, STATEMENT_TOP + 3.2f);
    sheet.left(9.5f, "※ 대학의 중요 일정(입시, 행사 등)이 있는 경우 허가가 취소될 수 있음.", LEFT + 2, STATEMENT_TOP + 9);
    sheet.center(BODY, "위와 같이 상기 시설물의 사용을 허가함.", center, STATEMENT_TOP + 28.5f);
    sheet.center(BODY, "%d년   %d월   %d일".formatted(writtenOn.getYear(), writtenOn.getMonthValue(), writtenOn.getDayOfMonth()), center, STATEMENT_TOP + 57.5f);
    sheet.right(BODY, "교무처 학사지원과", RIGHT - 9, STATEMENT_TOP + 71);
  }

  private static void label(Sheet sheet, int column, int row, String text, String note) throws IOException {
    float x = (COLUMNS[column] + COLUMNS[column + 1]) / 2;
    float middle = rowTop(row) + ROW / 2;
    sheet.center(LABEL, text, x, note == null ? middle : middle - 1.7f);
    if (note != null) {
      sheet.center(SMALL, note, x, middle + 2.3f);
    }
  }

  private static void fill(Sheet sheet, Reservation it) throws IOException {
    sheet.fit("학생", 2, 3, 0);
    sheet.fit(it.department(), 4, 5, 0);
    sheet.fit(it.name(), 2, 3, 1);
    sheet.fit(it.studentId(), 4, 5, 1);
    sheet.fit(it.phone(), 2, 3, 2);
    sheet.fit(it.organization(), 4, 5, 2);
    sheet.fit(it.purpose(), 1, 5, 3);
    sheet.fit(it.number(), 1, 3, 4);
    sheet.fit(it.people() + "명", 4, 5, 4);
    sheet.fit(it.room().isEmpty() ? it.building() : it.building() + " " + it.room() + "호", 1, 5, 5);
    sheet.fit(time(it.date(), it.start()) + "   ~   " + time(it.date(), it.end()), 1, 5, 6);
  }

  private static String time(LocalDate date, LocalTime time) {
    return "%d월 %d일 %02d시 %02d분".formatted(date.getMonthValue(), date.getDayOfMonth(), time.getHour(), time.getMinute());
  }

  /** 왼쪽 위를 0으로 두고 mm로 그리는 종이 */
  private record Sheet(PDPageContentStream content, PDFont gothic) {

    void line(float x1, float y1, float x2, float y2) throws IOException {
      content.setLineWidth(0.5f);
      content.moveTo(x1 * POINTS_PER_MM, toPdfY(y1));
      content.lineTo(x2 * POINTS_PER_MM, toPdfY(y2));
      content.stroke();
    }

    void left(float size, String text, float x, float middle) throws IOException {
      write(gothic, size, text, x * POINTS_PER_MM, middle);
    }

    void right(float size, String text, float x, float middle) throws IOException {
      write(gothic, size, text, x * POINTS_PER_MM - width(gothic, size, text), middle);
    }

    void center(float size, String text, float x, float middle) throws IOException {
      center(gothic, size, text, x, middle);
    }

    void center(PDFont font, float size, String text, float x, float middle) throws IOException {
      write(font, size, text, x * POINTS_PER_MM - width(font, size, text) / 2, middle);
    }

    /** 칸 안에 모두 들어갈 때까지 글자를 줄이고 줄을 나눈다 */
    void fit(String value, int fromColumn, int toColumn, int row) throws IOException {
      String text = keepDrawable(value);
      float width = (COLUMNS[toColumn] - COLUMNS[fromColumn] - 4) * POINTS_PER_MM;
      float height = (ROW - 2) * POINTS_PER_MM;
      float size = VALUE;
      List<String> lines = wrap(text, size, width);
      while (size > SMALLEST_VALUE && lines.size() * size * LINE_HEIGHT > height) {
        size -= 0.5f;
        lines = wrap(text, size, width);
      }
      float x = (COLUMNS[fromColumn] + COLUMNS[toColumn]) / 2;
      float lineHeight = size * LINE_HEIGHT / POINTS_PER_MM;
      float first = rowTop(row) + ROW / 2 - lineHeight * (lines.size() - 1) / 2;
      for (int i = 0; i < lines.size(); i++) {
        center(size, lines.get(i), x, first + lineHeight * i);
      }
    }

    private List<String> wrap(String text, float size, float maxWidth) throws IOException {
      List<String> lines = new ArrayList<>();
      StringBuilder line = new StringBuilder();
      for (int codePoint : text.codePoints().toArray()) {
        String next = Character.toString(codePoint);
        if (!line.isEmpty() && width(gothic, size, line + next) > maxWidth) {
          lines.add(line.toString().strip());
          line.setLength(0);
        }
        line.append(next);
      }
      lines.add(line.toString().strip());
      return lines;
    }

    // 이모지처럼 글꼴에 없는 글자가 있으면 PDF를 만들지 못한다
    private String keepDrawable(String value) {
      StringBuilder kept = new StringBuilder();
      value.codePoints().mapToObj(Character::toString).filter(this::isDrawable).forEach(kept::append);
      return kept.toString().strip();
    }

    private boolean isDrawable(String letter) {
      try {
        gothic.encode(letter);
        return true;
      } catch (IllegalArgumentException | IOException e) {
        return false;
      }
    }

    private void write(PDFont font, float size, String text, float x, float middle) throws IOException {
      content.beginText();
      content.setFont(font, size);
      content.newLineAtOffset(x, toPdfY(middle) - size * MIDDLE);
      content.showText(text);
      content.endText();
    }

    private static float width(PDFont font, float size, String text) throws IOException {
      return font.getStringWidth(text) / 1000 * size;
    }

    private static float toPdfY(float y) {
      return PDRectangle.A4.getHeight() - y * POINTS_PER_MM;
    }
  }
}
