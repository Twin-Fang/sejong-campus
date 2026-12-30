package com.twinfang.sejongcampus.exam.application.service;

import com.twinfang.sejongcampus.exam.core.ExamPageHash;
import com.twinfang.sejongcampus.file.core.FileType;
import java.awt.Color;
import java.awt.Graphics2D;
import java.awt.image.BufferedImage;
import java.io.File;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.BitSet;
import java.util.List;
import java.util.function.IntPredicate;
import java.util.stream.IntStream;
import lombok.RequiredArgsConstructor;
import org.apache.pdfbox.Loader;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.text.PDFTextStripper;
import org.springframework.stereotype.Component;

/** 쪽마다 모양과 글자를 256비트로 줄인다. 캡처하거나 다시 저장해도 값이 조금만 달라져서 비슷한 쪽을 찾을 수 있다 */
@Component
@RequiredArgsConstructor
public class ExamPageHasher {

  private static final int MAX_PAGES = 50;
  private static final int RENDER_SIZE = 600;
  private static final int GRID = 64;
  private static final int SIDE = 16;
  private static final int INK = 40;
  private static final int MIN_INK_LINES = 8;
  private static final int MIN_TEXT = 100;
  private static final int SHINGLE = 8;

  private final ExamPreviewMaker previewMaker;

  public List<ExamPageHash> hash(FileType type, File file) throws IOException {
    List<ExamPageHash> pages = new ArrayList<>();
    if (type != FileType.PDF) {
      add(pages, 0, previewMaker.readImage(file, RENDER_SIZE), null);
      return pages;
    }
    try (PDDocument document = Loader.loadPDF(file)) {
      PDFTextStripper stripper = new PDFTextStripper();
      for (int page = 0; page < Math.min(document.getNumberOfPages(), MAX_PAGES); page++) {
        stripper.setStartPage(page + 1);
        stripper.setEndPage(page + 1);
        add(pages, page, previewMaker.renderPage(document, page, RENDER_SIZE), hashText(stripper.getText(document)));
      }
    }
    return pages;
  }

  // 빈 쪽은 모두 비슷해 보여서 뺀다
  private void add(List<ExamPageHash> pages, int page, BufferedImage image, byte[] text) {
    byte[] hash = image == null ? null : hashImage(toGray(image));
    if (hash != null) {
      pages.add(new ExamPageHash(page, hash, text));
    }
  }

  private int[][] toGray(BufferedImage image) {
    BufferedImage gray = new BufferedImage(image.getWidth(), image.getHeight(), BufferedImage.TYPE_BYTE_GRAY);
    Graphics2D graphics = gray.createGraphics();
    graphics.drawImage(image, 0, 0, Color.WHITE, null);
    graphics.dispose();
    return IntStream.range(0, gray.getHeight())
        .mapToObj(y -> gray.getRaster().getSamples(0, y, gray.getWidth(), 1, 0, (int[]) null)).toArray(int[][]::new);
  }

  // 캡처하면 여백이 달라지므로 글자나 그림이 있는 자리만 잘라서 본다
  private byte[] hashImage(int[][] gray) {
    int ink = median(gray) - INK;
    int[] rows = new int[gray.length];
    int[] columns = new int[gray[0].length];
    for (int y = 0; y < rows.length; y++) {
      for (int x = 0; x < columns.length; x++) {
        if (gray[y][x] < ink) {
          rows[y]++;
          columns[x]++;
        }
      }
    }
    int[] vertical = range(rows);
    int[] horizontal = range(columns);
    return vertical == null || horizontal == null ? null : hashFrequencies(shrink(gray, vertical, horizontal));
  }

  private int median(int[][] gray) {
    int[] counts = new int[256];
    Arrays.stream(gray).flatMapToInt(Arrays::stream).forEach(value -> counts[value]++);
    int left = gray.length * gray[0].length / 2;
    int value = 0;
    while ((left -= counts[value]) > 0) {
      value++;
    }
    return value;
  }

  private int[] range(int[] inkCounts) {
    int[] lines = IntStream.range(0, inkCounts.length).filter(i -> inkCounts[i] >= 2).toArray();
    return lines.length < MIN_INK_LINES ? null : new int[]{lines[0], lines[lines.length - 1] + 1};
  }

  // 칸마다 평균을 낸다
  private double[][] shrink(int[][] gray, int[] vertical, int[] horizontal) {
    double[][] small = new double[GRID][GRID];
    for (int row = 0; row < GRID; row++) {
      for (int column = 0; column < GRID; column++) {
        int left = at(horizontal, column);
        int right = Math.max(left + 1, at(horizontal, column + 1));
        int top = at(vertical, row);
        small[row][column] = Arrays.stream(gray, top, Math.max(top + 1, at(vertical, row + 1)))
            .flatMapToInt(line -> Arrays.stream(line, left, right)).average().orElseThrow();
      }
    }
    return small;
  }

  private int at(int[] range, int cell) {
    return range[0] + (range[1] - range[0]) * cell / GRID;
  }

  // 지각 해시(pHash). 코사인 변환에서 큰 모양을 나타내는 낮은 주파수만 가운데 값과 견준다
  private byte[] hashFrequencies(double[][] small) {
    double[] frequencies = new double[SIDE * SIDE];
    for (int i = 0; i < frequencies.length; i++) {
      for (int y = 0; y < GRID; y++) {
        for (int x = 0; x < GRID; x++) {
          frequencies[i] += small[y][x] * cosine(i / SIDE, y) * cosine(i % SIDE, x);
        }
      }
    }
    double middle = Arrays.stream(frequencies).skip(1).sorted().skip(frequencies.length / 2 - 1).findFirst().orElseThrow();
    return toBytes(i -> frequencies[i] > middle);
  }

  private double cosine(int frequency, int at) {
    return Math.cos((2 * at + 1) * frequency * Math.PI / (2 * GRID)) * (frequency == 0 ? Math.sqrt(0.5) : 1);
  }

  // SimHash. 이어진 글자 묶음마다 해시를 내고 비트마다 많은 쪽을 고른다
  private byte[] hashText(String pageText) {
    String text = pageText.replaceAll("[^\\p{L}\\p{N}]", "").toLowerCase();
    if (text.length() < MIN_TEXT) {
      return null;
    }
    int[] votes = new int[ExamPageHash.BYTES * 8];
    for (int i = 0; i + SHINGLE <= text.length(); i++) {
      BitSet bits = BitSet.valueOf(sha256(text.substring(i, i + SHINGLE)));
      for (int bit = 0; bit < votes.length; bit++) {
        votes[bit] += bits.get(bit) ? 1 : -1;
      }
    }
    return toBytes(i -> votes[i] > 0);
  }

  private byte[] toBytes(IntPredicate isSet) {
    BitSet bits = new BitSet();
    IntStream.range(0, ExamPageHash.BYTES * 8).filter(isSet).forEach(bits::set);
    return Arrays.copyOf(bits.toByteArray(), ExamPageHash.BYTES);
  }

  private byte[] sha256(String text) {
    try {
      return MessageDigest.getInstance("SHA-256").digest(text.getBytes(StandardCharsets.UTF_8));
    } catch (NoSuchAlgorithmException e) {
      throw new IllegalStateException(e);
    }
  }
}
