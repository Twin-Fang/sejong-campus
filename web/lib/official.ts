import type { FeedMember } from "./api";

export const ACCOUNTS = "/community/accounts";
/** 올린 학생이나 단체의 프로필 */
export const authorPath = ({ memberId, official }: FeedMember) => (official ? `${ACCOUNTS}/${memberId}` : `/members/${memberId}`);
/** "OO 님", 단체는 이름만 */
export const authorLabel = ({ name, official }: FeedMember) => (official ? name : `${name} 님`);
