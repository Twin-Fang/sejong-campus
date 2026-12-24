package com.twinfang.sejongcampus.exam.application.service;

import com.twinfang.sejongcampus.file.core.FileType;
import java.awt.Color;
import java.awt.Graphics2D;
import java.awt.RenderingHints;
import java.awt.image.BufferedImage;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.IOException;
import java.util.Iterator;
import javax.imageio.ImageIO;
import javax.imageio.ImageReadParam;
import javax.imageio.ImageReader;
import javax.imageio.stream.ImageInputStream;
import lombok.extern.slf4j.Slf4j;
import org.apache.pdfbox.Loader;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.pdmodel.common.PDRectangle;
import org.apache.pdfbox.rendering.PDFRenderer;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Component;

// 사기 전에 보여 줄 첫 장. 글자를 읽을 수 없는 크기로 줄여 저장하므로 화면에서 키워도 내용이 드러나지 않는다
@Slf4j
@Component
public class ExamPreviewMaker {

  private static final int PREVIEW_WIDTH = 72;
  private static final int RENDER_WIDTH = 600;

  // 미리보기를 만들지 못해도 자료는 올릴 수 있어야 한다
  public byte[] make(FileType type, Resource file) {
    try {
      BufferedImage first = type == FileType.PDF ? renderPdf(file.getFile()) : readImage(file.getFile());
      return first == null ? null : shrink(first);
    } catch (IOException | RuntimeException e) {
      log.warn("미리보기를 만들지 못했습니다: {}", e.getClass().getSimpleName());
      return null;
    }
  }

  private BufferedImage renderPdf(File file) throws IOException {
    try (PDDocument document = Loader.loadPDF(file)) {
      if (document.getNumberOfPages() == 0) {
        return null;
      }
      PDRectangle page = document.getPage(0).getCropBox();
      return new PDFRenderer(document).renderImage(0, RENDER_WIDTH / Math.max(page.getWidth(), page.getHeight()));
    }
  }

  // 아주 큰 사진이 메모리를 다 쓰지 않게 건너뛰며 읽는다
  private BufferedImage readImage(File file) throws IOException {
    try (ImageInputStream input = ImageIO.createImageInputStream(file)) {
      Iterator<ImageReader> readers = ImageIO.getImageReaders(input);
      if (!readers.hasNext()) {
        return null;
      }
      ImageReader reader = readers.next();
      try {
        reader.setInput(input);
        ImageReadParam param = reader.getDefaultReadParam();
        int step = Math.max(1, Math.max(reader.getWidth(0), reader.getHeight(0)) / RENDER_WIDTH);
        param.setSourceSubsampling(step, step, 0, 0);
        return reader.read(0, param);
      } finally {
        reader.dispose();
      }
    }
  }

  private byte[] shrink(BufferedImage image) throws IOException {
    int height = Math.clamp((long) PREVIEW_WIDTH * image.getHeight() / image.getWidth(), 1, PREVIEW_WIDTH * 2);
    BufferedImage small = new BufferedImage(PREVIEW_WIDTH, height, BufferedImage.TYPE_INT_RGB);
    Graphics2D graphics = small.createGraphics();
    graphics.setRenderingHint(RenderingHints.KEY_INTERPOLATION, RenderingHints.VALUE_INTERPOLATION_BILINEAR);
    graphics.drawImage(image, 0, 0, PREVIEW_WIDTH, height, Color.WHITE, null);
    graphics.dispose();
    ByteArrayOutputStream out = new ByteArrayOutputStream();
    ImageIO.write(small, "png", out);
    return out.toByteArray();
  }
}
