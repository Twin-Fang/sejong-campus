/** 프로필. 사진과 스토리를 누르면 modal에 창으로 열린다 */
export default function MembersLayout({ children, modal }: { children: React.ReactNode; modal: React.ReactNode }) {
  return <>{children}{modal}</>;
}
