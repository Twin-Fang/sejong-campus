import { useCallback, useEffect, useMemo, useState } from "react";
import { getCafeteriaMenus, getGameFoods, type GameFoods, type ReelFood } from "./api";
import { reasonOf } from "./community";
import { groupFoods, type FoodGroup } from "./game";

/** 점심 메뉴 추천이 고르는 음식. 관리자가 바꾼 것이 바로 보이게 화면을 다시 볼 때마다 새로 받는다. active가 거짓이면 받지 않는다 */
export function useGameFoods(cafeteria: boolean, active: boolean) {
  const [foods, setFoods] = useState<GameFoods | null>(null), [menus, setMenus] = useState<ReelFood[] | null>(null), [error, setError] = useState("");
  /** 지금 음식을 받는다. 받지 못하면 null이고 보던 것은 그대로 둔다 */
  const refresh = useCallback(async (): Promise<FoodGroup[] | null> => {
    try {
      if (cafeteria) {
        const found = await getCafeteriaMenus();
        setMenus(found);
        setError("");
        return groupFoods({ menus: found });
      }
      const found = await getGameFoods();
      setFoods(found);
      setError("");
      return groupFoods({ foods: found });
    } catch (err) {
      setError(reasonOf(err));
      return null;
    }
  }, [cafeteria]);
  useEffect(() => {
    if (!active) return;
    const load = () => { if (document.visibilityState === "visible") void refresh(); };
    const timer = setTimeout(load, 0);
    document.addEventListener("visibilitychange", load);
    return () => { clearTimeout(timer); document.removeEventListener("visibilitychange", load); };
  }, [refresh, active]);
  const groups = useMemo(() => (cafeteria ? menus && groupFoods({ menus }) : foods && groupFoods({ foods })), [cafeteria, menus, foods]);
  return { groups, error: groups ? "" : error, refresh };
}
export type GameMenu = ReturnType<typeof useGameFoods>;
