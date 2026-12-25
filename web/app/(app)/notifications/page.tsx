"use client";

import { NotificationList } from "@/components/notifications/NotificationList";
import s from "@/components/notifications/notifications.module.css";
import { LoadFailed } from "@/components/state/AppStates";

/** 알림함. 앱의 알림함과 목록, 순서, 읽음이 같다 */
export default function NotificationsPage() {
  return <div className={s.page}><NotificationList title={<h1>알림</h1>} failed={(error) => <LoadFailed title="알림을 불러오지 못했어요" desc={error} />} /></div>;
}
