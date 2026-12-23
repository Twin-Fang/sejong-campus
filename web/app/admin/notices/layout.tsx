import { Paper } from "@mantine/core";

// 이 화면의 버튼과 고른 줄은 회색 바탕이라 흰 판 위에 올려야 보인다
export default function NoticesLayout({ children }: { children: React.ReactNode }) {
  return <Paper withBorder p="lg">{children}</Paper>;
}
