export async function register() {
  if (process.env.NEXT_RUNTIME === "nodejs" && process.env.LOG_DIR) {
    (await import("./lib/dailyLog")).writeDailyLog(process.env.LOG_DIR);
  }
}
