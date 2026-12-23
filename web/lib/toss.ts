import { createOrder, type CreditProduct } from "./api";

// 토스페이먼츠 결제창(API 개별 연동). https://docs.tosspayments.com/sdk/v2/js
type TossPayments = (clientKey: string) => {
  payment: (options: { customerKey: string }) => {
    requestPayment: (options: { method: "CARD"; amount: { currency: "KRW"; value: number }; orderId: string; orderName: string; successUrl: string; failUrl: string }) => Promise<void>;
  };
};
declare global { interface Window { TossPayments?: TossPayments } }

const SDK = "https://js.tosspayments.com/v2/standard";

// 결제할 때만 받는다
function loadSdk(): Promise<TossPayments> {
  if (window.TossPayments) return Promise.resolve(window.TossPayments);
  return new Promise((resolve, reject) => {
    const script = document.createElement("script");
    script.src = SDK;
    script.onload = () => (window.TossPayments ? resolve(window.TossPayments) : reject(new Error("결제창을 불러오지 못했어요.")));
    script.onerror = () => { script.remove(); reject(new Error("결제창을 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.")); };
    document.head.append(script);
  });
}

/** 주문을 만들고 결제창을 연다. 끝나면 /charge/done으로 옮겨 간다. */
export async function openPayment(product: CreditProduct): Promise<void> {
  const toss = await loadSdk();
  const { orderId, amount, orderName, clientKey, customerKey } = await createOrder(product);
  const done = `${location.origin}/charge/done`;
  await toss(clientKey).payment({ customerKey }).requestPayment({ method: "CARD", amount: { currency: "KRW", value: amount }, orderId, orderName, successUrl: done, failUrl: done });
}
