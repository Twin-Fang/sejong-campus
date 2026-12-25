"""김박사넷에서 세종대 교수의 상세 주소를 찾는다. 이름과 학과로 맞추고 주소만 쓴다. 한줄평과 평점은 허락 없이 가져오지 않는다."""

import re
from collections import Counter, defaultdict

import httpx
from bs4 import BeautifulSoup

from app.site import fetch

PHDKIM = "https://phdkim.net"
SEJONG = f"{PHDKIM}/professor/search/university/56"


async def list_people(site: httpx.AsyncClient) -> dict[str, tuple[str, str]]:
    """상세 주소마다 이름과 학과. 내려 달라고 한 교수는 이름이 가려져 있어 맞춰지지 않는다."""
    university = BeautifulSoup(await fetch(site, SEJONG), "html.parser")
    departments = {link["href"] for link in university.select("a[href^='/professor/search/department/']")}
    if not departments:
        raise ValueError("김박사넷에서 학과를 찾지 못했습니다")
    people = {}
    for path in sorted(departments):
        page = BeautifulSoup(await fetch(site, f"{PHDKIM}{path}"), "html.parser")
        for link in page.select("a[href^='/professor/'][href$='/info']"):
            name, department = link.select_one(".name"), link.select_one(".university, .department")
            people[f"{PHDKIM}{link['href']}"] = (
                " ".join(name.get_text().split()), department.get_text().strip().removeprefix("세종대학교").strip()
            )
    return people


# 어느 학과에나 들어가 같은 학과라는 근거가 되지 않는 말
COMMON_WORDS = {"학과", "학부", "전공", "공학", "융합", "시스", "스템"}


def read_pairs(text: str) -> set[str]:
    return {word[i : i + 2] for word in re.findall(r"\w+", text) for i in range(len(word) - 1)} - COMMON_WORDS


def link_professors(professors: list[dict], people: dict[str, tuple[str, str]]) -> list[dict]:
    """이름이 양쪽에 한 명뿐이고 학과 이름도 겹칠 때만 잇는다. 음악과와 국제학부처럼 이름만 같은 사람이 실제로 있다."""
    ours = Counter(professor["name"].replace(" ", "") for professor in professors)
    theirs: defaultdict[str, list[tuple[str, str]]] = defaultdict(list)
    for url, (name, department) in people.items():
        theirs[name.replace(" ", "")].append((url, department))

    def find_url(professor: dict) -> str | None:
        name = professor["name"].replace(" ", "")
        if ours[name] != 1 or len(theirs[name]) != 1:
            return None
        url, department = theirs[name][0]
        return url if read_pairs(f"{professor['department']} {professor['major']}") & read_pairs(department) else None

    return [{**professor, "phdkimUrl": find_url(professor)} for professor in professors]
