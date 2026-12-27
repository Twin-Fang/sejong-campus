/** 메뉴의 색 아이콘. 앱의 app/assets/icons/menu와 같은 그림이다 */
export function MenuIcon({ name, size = 32 }: { name: string; size?: number }) {
  // eslint-disable-next-line @next/next/no-img-element
  return <img className="menu-ic" src={`/icons/menu/${name}.svg`} alt="" width={size} height={size} />;
}
