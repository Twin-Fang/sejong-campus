"use client";

// baseline.css는 body 글꼴과 줄 높이를 바꿔 학생 화면까지 번지므로 빼고, 쓰는 부품의 CSS만 순서대로 불러온다
import "@mantine/core/styles/default-css-variables.css";
import "@mantine/core/styles/global.css";
import "@mantine/core/styles/Alert.css";
import "@mantine/core/styles/Group.css";
import "@mantine/core/styles/Stack.css";
import "@mantine/core/styles/ScrollArea.css";
import "@mantine/core/styles/UnstyledButton.css";
import "@mantine/core/styles/Paper.css";
import "@mantine/core/styles/Popover.css";
import "@mantine/core/styles/CloseButton.css";
import "@mantine/core/styles/Loader.css";
import "@mantine/core/styles/Overlay.css";
import "@mantine/core/styles/ModalBase.css";
import "@mantine/core/styles/Input.css";
import "@mantine/core/styles/InlineInput.css";
import "@mantine/core/styles/Checkbox.css";
import "@mantine/core/styles/Combobox.css";
import "@mantine/core/styles/ActionIcon.css";
import "@mantine/core/styles/AppShell.css";
import "@mantine/core/styles/Badge.css";
import "@mantine/core/styles/Burger.css";
import "@mantine/core/styles/Button.css";
import "@mantine/core/styles/Modal.css";
import "@mantine/core/styles/NavLink.css";
import "@mantine/core/styles/NumberInput.css";
import "@mantine/core/styles/PasswordInput.css";
import "@mantine/core/styles/Pill.css";
import "@mantine/core/styles/PillsInput.css";
import "@mantine/core/styles/Progress.css";
import "@mantine/core/styles/FloatingIndicator.css";
import "@mantine/core/styles/Radio.css";
import "@mantine/core/styles/SegmentedControl.css";
import "@mantine/core/styles/Switch.css";
import "@mantine/core/styles/Table.css";
import "@mantine/core/styles/Tabs.css";
import "@mantine/charts/styles.css";
import { Badge, createTheme, MantineProvider, Modal, Switch, type CSSVariablesResolver } from "@mantine/core";
import type { ReactNode } from "react";

const theme = createTheme({
  fontFamily: "var(--seed-font-family)",
  headings: { fontFamily: "var(--seed-font-family)" },
  defaultRadius: "md",
  primaryColor: "crimson",
  primaryShade: 6,
  // 창이 열려 있어도 저장 알림(Toaster)이 보이게 그보다 아래에 둔다
  components: {
    Modal: Modal.extend({ defaultProps: { zIndex: 19 } }),
    Badge: Badge.extend({ defaultProps: { size: "lg" } }),
    Switch: Switch.extend({ defaultProps: { withThumbIndicator: false } }),
  },
  // globals.css의 세종 크림슨 단계와 같은 값이다
  colors: { crimson: ["#fdf0f2", "#fbe1e6", "#f7c6cf", "#f09aab", "#e2607a", "#d63055", "#c3002f", "#a60028", "#870021", "#650019"] },
});

// 바탕과 글자 색은 SEED 토큰을 따라가 학생 화면과 같다
const seed = {
  "--mantine-color-body": "var(--seed-color-bg-layer-default)",
  "--mantine-color-text": "var(--seed-color-fg-neutral)",
  "--mantine-color-dimmed": "var(--seed-color-fg-neutral-muted)",
  "--mantine-color-placeholder": "var(--seed-color-fg-placeholder)",
  "--mantine-color-default-border": "var(--seed-color-stroke-neutral-weak)",
  "--mantine-color-error": "var(--seed-color-fg-critical)",
};
const resolver: CSSVariablesResolver = () => ({ variables: {}, light: seed, dark: {} });

export function AdminTheme({ children }: { children: ReactNode }) {
  return <MantineProvider theme={theme} cssVariablesResolver={resolver} forceColorScheme="light">{children}</MantineProvider>;
}
