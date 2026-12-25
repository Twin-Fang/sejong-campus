export const MAX_FILES = 5;
export const MAX_BYTES = 10 * 1024 * 1024;
const MAX_EDGE = 2048;
/** 채팅으로 보내는 문서. 서버의 CHAT_FILE과 같다 */
export const ACCEPT_DOCUMENTS = ".pdf,.doc,.docx,.xls,.xlsx,.ppt,.pptx,.hwp,.hwpx";
export const ACCEPT = `.jpg,.jpeg,.png,.gif,.webp,${ACCEPT_DOCUMENTS}`;

export const isImage = (file: { contentType: string }) => file.contentType.startsWith("image/");
/** 카드에 적는 파일 종류. "계획표.pdf"는 "PDF" */
export const extensionOf = (name: string) => name.split(".").pop()!.toUpperCase();
export const sizeLabel = (bytes: number) => (bytes < 1024 * 1024 ? `${Math.max(1, Math.round(bytes / 1024))}KB` : `${(bytes / 1024 / 1024).toFixed(1)}MB`);

/** 큰 사진은 올리기 전에 줄인다. 휴대폰 사진은 한 장이 10MB를 넘기도 한다. 움직이는 GIF와 작은 사진은 그대로 둔다 */
export async function prepare(file: File): Promise<File> {
  if (!/^image\/(jpeg|png|webp)$/.test(file.type)) return checkSize(file);
  const image = await createImageBitmap(file).catch(() => null);
  if (!image) return checkSize(file);
  const scale = MAX_EDGE / Math.max(image.width, image.height);
  if (scale >= 1) return checkSize(file);
  const canvas = document.createElement("canvas");
  canvas.width = Math.round(image.width * scale);
  canvas.height = Math.round(image.height * scale);
  const context = canvas.getContext("2d")!;
  // JPG는 투명한 곳이 검게 나온다
  context.fillStyle = "white";
  context.fillRect(0, 0, canvas.width, canvas.height);
  context.drawImage(image, 0, 0, canvas.width, canvas.height);
  const blob = await new Promise<Blob | null>((done) => canvas.toBlob(done, "image/jpeg", 0.85));
  return blob ? new File([blob], file.name.replace(/\.\w+$/, "") + ".jpg", { type: "image/jpeg" }) : checkSize(file);
}

function checkSize(file: File): File {
  if (file.size > MAX_BYTES) throw new Error("파일 하나에 10MB까지 올릴 수 있어요.");
  return file;
}
