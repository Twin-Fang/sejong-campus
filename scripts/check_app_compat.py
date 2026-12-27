#!/usr/bin/env python3
"""스토어에 나간 앱이 배포할 서버에서도 되는지 소스 코드를 비교한다.

앱은 심사를 기다리느라 서버보다 늦게 나간다. 앱 버전의 태그에 있는 서버와 배포할 서버를 비교해 앱이 깨질 변경을 찾는다.

  python3 scripts/check_app_compat.py                  # App Store에 나간 버전과 지금 커밋
  python3 scripts/check_app_compat.py --app v0.70.0 --server origin/develop

찾은 것이 없으면 0, 있으면 1, 비교하지 못했으면 2로 끝난다. 관리자와 워커가 쓰는 API, 실시간 채널, 동작만 바뀐 것은 보지 않는다.
"""
import argparse
import io
import json
import re
import subprocess
import sys
import tarfile
import urllib.request

APP_STORE_ID = "6851184927"
SERVER = "server/src/main/java"
REQUIRED = re.compile(r"@(NotNull|NotBlank|NotEmpty)\b")
NUMBERS = {"int", "long", "double", "float", "Integer", "Long", "Double", "Float", "BigDecimal", "short", "Short"}
LISTS = {"List", "Set", "Collection"}


def store_version():
    url = f"https://itunes.apple.com/lookup?id={APP_STORE_ID}&country=kr"
    with urllib.request.urlopen(url, timeout=30) as response:
        results = json.loads(response.read(), strict=False)["results"]
    if not results:
        raise RuntimeError("App Store에서 앱을 찾지 못했어요. --app으로 버전을 적어 주세요.")
    return "v" + results[0]["version"]


def read_files(ref, path, suffix):
    archive = subprocess.run(["git", "archive", ref, path], check=True, capture_output=True).stdout
    with tarfile.open(fileobj=io.BytesIO(archive)) as tar:
        return {it.name: tar.extractfile(it).read().decode() for it in tar if it.isfile() and it.name.endswith(suffix)}


def closing(text, start):
    """start에 있는 괄호를 닫는 자리. 문자열 안의 괄호는 세지 않는다"""
    depth = 0
    for match in re.compile(r'"(?:\\.|[^"\\])*"|[()]').finditer(text, start):
        depth += {"(": 1, ")": -1}.get(match.group(), 0)
        if depth == 0:
            return match.start()
    raise ValueError("괄호가 닫히지 않았어요")


def split_top(text):
    parts, depth, last = [], 0, 0
    for match in re.finditer(r'"(?:\\.|[^"\\])*"|[()<>{},]', text):
        token = match.group()
        if token in ("(", "<", "{"):
            depth += 1
        elif token in (")", ">", "}"):
            depth -= 1
        elif token == "," and depth == 0:
            parts.append(text[last:match.start()])
            last = match.end()
    return [part.strip() for part in [*parts, text[last:]] if part.strip()]


def parse_variable(text):
    """'@NotNull UUID id'를 (이름, 타입, 앞에 붙은 애너테이션)으로 나눈다"""
    annotations = ""
    while match := re.match(r"@[\w.]+\s*", text):
        end = match.end()
        if text[end:end + 1] == "(":
            end = closing(text, end) + 1
        annotations += text[:end] + " "
        text = text[end:].strip()
    kind, name = text.rsplit(None, 1)
    return name, re.sub(r"@\w+(\([^()]*\))?\s*", "", kind), annotations


class Server:
    def __init__(self, ref):
        self.records, self.enums, self.imports, self.endpoints = {}, {}, {}, {}
        for path, raw in read_files(ref, SERVER, ".java").items():
            text = re.sub(r'"(?:\\.|[^"\\])*"|/\*[\s\S]*?\*/|//[^\n]*', lambda it: it.group() if it.group()[0] == '"' else " ", raw)
            owner = path.rsplit("/", 1)[1][:-5]
            self.imports[owner] = {name: outer for outer, name in re.findall(r"import [\w.]*?\.(?:([A-Z]\w*)\.)?([A-Z]\w*);", text)}
            declarations = list(re.finditer(r"\brecord (\w+)(?:<[^>]*>)?\s*\(", text))
            for match in declarations:
                body = text[match.end():closing(text, match.end() - 1)]
                self.records[owner, match.group(1)] = {name: (kind, notes) for name, kind, notes in map(parse_variable, split_top(body))}
            # 옛 앱을 위해 메서드로 돌려주는 칸
            for method in re.finditer(r"@JsonProperty\s+public ([\w.<>\[\], ]+) (\w+)\(\)", text):
                record = [it for it in declarations if it.start() < method.start()][-1].group(1)
                self.records[owner, record][method.group(2)] = method.group(1), ""
            for name, body in re.findall(r"\benum (\w+)[^{]*\{([^;]*)", text):
                self.enums[owner, name] = {it.group() for part in split_top(body.rstrip(" \n}")) if (it := re.match(r"[A-Z][A-Z0-9_]*", part))}
            if owner.endswith("Controller"):
                self.read_controller(owner, text)

    def read_controller(self, owner, text):
        base = re.search(r'@RequestMapping\("([^"]*)"\)', text)
        base = base.group(1) if base else ""
        if re.match(r"/api/(admin|internal)\b", base):
            return
        for match in re.finditer(r"@(Get|Post|Put|Delete|Patch)Mapping\b(\([^)]*\))?", text):
            method = re.compile(r"\bpublic\s+([\w.<>\[\], ?]+?)\s+\w+\s*\(").search(text, match.end())
            params = text[method.end():closing(text, method.end() - 1)]
            for path in re.findall(r'"(/[^"]*)"', match.group(2) or "") or [""]:
                key = match.group(1).upper(), re.sub(r"\{[^}]*\}", "{}", base + path)
                self.endpoints[key] = owner, method.group(1), [parse_variable(it) for it in split_top(params)]

    def find(self, table, owner, kind):
        """owner 파일에서 쓴 타입 이름이 가리키는 선언"""
        outer, _, name = kind.rpartition(".")
        for place in (outer, owner, self.imports.get(owner, {}).get(name), name):
            if place and (place, name) in table:
                return place, name
        return None

    def declared(self, table, owner, kind):
        return [key for it in re.findall(r"[A-Z][\w.]*", kind) if (key := self.find(table, owner, it))]

    def json_kind(self, owner, kind):
        name = re.match(r"[\w.]+", kind).group()
        if name == "Optional":
            return self.json_kind(owner, kind[kind.index("<") + 1:-1])
        if name in LISTS or kind.endswith("[]") and kind != "byte[]":
            return "목록"
        if name in NUMBERS:
            return "숫자"
        if name in ("boolean", "Boolean"):
            return "참거짓"
        return "객체" if name == "Map" or self.find(self.records, owner, name) else "글자"


def label(key):
    return key[1] if key[0] == key[1] else ".".join(key)


class Comparison:
    def __init__(self, old, new, app_source):
        self.old, self.new, self.app = old, new, app_source
        self.found, self.seen = {}, set()

    def add(self, message, endpoint):
        self.found.setdefault(message, " ".join(endpoint))

    def used(self, name):
        return re.search(rf"""['"]{re.escape(name)}['"]""", self.app)

    def run(self):
        for endpoint, (old_owner, old_return, old_params) in self.old.endpoints.items():
            if endpoint not in self.new.endpoints:
                self.add("API가 없어졌어요", endpoint)
                continue
            new_owner, new_return, new_params = self.new.endpoints[endpoint]
            self.compare(endpoint, (old_owner, old_return), (new_owner, new_return), False)
            old_named = {name: (kind, notes) for name, kind, notes in old_params}
            for name, kind, notes in new_params:
                if "@RequestBody" in notes:
                    before = next((it for it, its_notes in old_named.values() if "@RequestBody" in its_notes), None)
                    if before:
                        self.compare(endpoint, (old_owner, before), (new_owner, kind), True)
                elif "@RequestParam" in notes and not re.search(r"required\s*=\s*false|defaultValue", notes) and name not in old_named:
                    self.add(f"주소에 필수 값이 생겼어요: `{name}`", endpoint)
        return self.found

    def compare(self, endpoint, before, after, request):
        for old_enum, new_enum in zip(self.old.declared(self.old.enums, *before), self.new.declared(self.new.enums, *after)):
            if request:
                for value in sorted(self.old.enums[old_enum] - self.new.enums[new_enum]):
                    self.add(f"보낼 수 있던 값이 없어졌어요: `{label(old_enum)}.{value}`", endpoint)
        for old_key, new_key in zip(self.old.declared(self.old.records, *before), self.new.declared(self.new.records, *after)):
            if (old_key, new_key, request) in self.seen:
                continue
            self.seen.add((old_key, new_key, request))
            self.compare_fields(endpoint, old_key, new_key, request)

    def compare_fields(self, endpoint, old_key, new_key, request):
        old_fields, new_fields = self.old.records[old_key], self.new.records[new_key]
        for name, (kind, notes) in new_fields.items():
            if request and REQUIRED.search(notes) and (name not in old_fields or not REQUIRED.search(old_fields[name][1])):
                self.add(f"요청에 필수 칸이 생겼어요: `{label(new_key)}.{name}`", endpoint)
        for name, (kind, _) in old_fields.items():
            if name not in new_fields:
                if not request and self.used(name):
                    self.add(f"앱이 읽는 응답 칸이 없어졌어요: `{label(old_key)}.{name}`", endpoint)
                continue
            new_kind = new_fields[name][0]
            shapes = self.old.json_kind(old_key[0], kind), self.new.json_kind(new_key[0], new_kind)
            if shapes[0] != shapes[1] and (request or self.used(name)):
                self.add(f"칸의 모양이 바뀌었어요: `{label(old_key)}.{name}` ({shapes[0]} → {shapes[1]})", endpoint)
            self.compare(endpoint, (old_key[0], kind), (new_key[0], new_kind), request)


def main():
    parser = argparse.ArgumentParser(description="스토어에 나간 앱과 배포할 서버를 비교한다")
    parser.add_argument("--app", help="앱 버전의 태그. 적지 않으면 App Store에 나간 버전")
    parser.add_argument("--server", default="HEAD", help="배포할 서버의 커밋")
    args = parser.parse_args()
    app = args.app or store_version()
    old = Server(app)
    if not old.endpoints:
        raise RuntimeError(f"{app}에서 API를 찾지 못했어요.")
    found = Comparison(old, Server(args.server), "\n".join(read_files(app, "app/lib", ".dart").values())).run()
    print(f"### 스토어 앱 {app}과 서버 비교\n\nAPI {len(old.endpoints)}개를 비교했어요.\n")
    if not found:
        print("앱이 깨질 변경을 찾지 못했어요.")
        return 0
    print(f"{app} 앱을 쓰는 학생에게 문제가 될 수 있는 변경이 {len(found)}개 있어요.\n\n| 바뀐 것 | API |\n|---|---|")
    for message, endpoint in found.items():
        print(f"| {message} | `{endpoint}` |")
    return 1


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, RuntimeError, ValueError, subprocess.CalledProcessError) as error:
        detail = getattr(error, "stderr", None)
        print(f"비교하지 못했어요: {detail.decode().strip() if detail else error}", file=sys.stderr)
        sys.exit(2)
