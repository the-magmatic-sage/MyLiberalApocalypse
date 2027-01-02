"""Builds graphify-out/graph.json. Graphify cannot read GDScript, so this finds
the scripts, functions, signals, data files and doc sections for it.

Needs: pip install graphifyy. Then:
    graphify query x --seed "area:Level-up cards" --depth 1     one part of the game: files, docs, pull requests
    graphify query "what damages zombies?"                      anything else
    graphify section "docs/ARCHITECTURE.md#Weapons"             one section instead of the whole document

The areas are listed in tools/map_areas.json: add a row for a new part of the game.
Notes that do not belong in a public repository can be added to a copy kept elsewhere:
    python3 tools/map_code.py --notes NOTES.json --out GRAPH.json
NOTES.json maps an area's name to lists such as "decided", "open" and "threads".
"""
import argparse
import json
import pathlib
import re

from graphify.build import build_from_json
from graphify.cluster import cluster
from graphify.export import to_json

ROOT = pathlib.Path(__file__).resolve().parent.parent
options = argparse.ArgumentParser()
options.add_argument("--notes", type=pathlib.Path)
options.add_argument("--out", type=pathlib.Path, default=ROOT / "graphify-out/graph.json")
options = options.parse_args()
nodes, edges = {}, []


def add(node_id, label, path, line, kind, **more):
    nodes[node_id] = {"id": node_id, "label": label, "file_type": kind,
                      "source_file": path, "source_location": f"L{line}", **more}


def link(source, target, relation, path):
    edges.append({"source": source, "target": target, "relation": relation,
                  "confidence": "EXTRACTED", "source_file": path, "weight": 1.0})


scripts, classes, functions, bodies = {}, {}, {}, []
for file in sorted(ROOT.glob("scripts/**/*.gd")) + sorted(ROOT.glob("tests/*.gd")):
    path = file.relative_to(ROOT).as_posix()
    text = file.read_text()
    scripts[path] = text
    name = re.search(r"^class_name (\w+)", text, re.M)
    add(path, name.group(1) if name else file.name, path, 1, "code")
    if name:
        classes[name.group(1)] = path
    owner = path
    for number, line in enumerate(text.splitlines(), 1):
        if found := re.match(r"(?:static )?func (\w+)", line):
            owner = f"{path}:{found.group(1)}"
            add(owner, f"{found.group(1)}()", path, number, "code")
            functions.setdefault(found.group(1), []).append(owner)
            link(path, owner, "contains", path)
        elif found := re.match(r"signal (\w+)", line):
            add(f"{path}:{found.group(1)}", f"signal {found.group(1)}", path, number, "code")
            link(path, f"{path}:{found.group(1)}", "contains", path)
        else:
            bodies.append((owner, path, line.split("#")[0]))

for file in sorted(ROOT.glob("data/*.json")):
    path = file.relative_to(ROOT).as_posix()
    add(path, file.name, path, 1, "code")

for owner, path, line in bodies:
    for table in re.findall(r'Db\.(?:table|row)\("(\w+)"', line):
        link(owner, f"data/{table}.json", "reads", path)
    for name in set(re.findall(r"\b[A-Z]\w+\b", line)) & classes.keys():
        if classes[name] != path:
            link(owner, classes[name], "uses", path)
    for name in re.findall(r"\b(\w+)\(", line):
        # A name with several owners is only linked when one is in the same file.
        owners = functions.get(name, [])
        here = [o for o in owners if o.startswith(path + ":")]
        for target in here or (owners if len(owners) == 1 else []):
            if target != owner:
                link(owner, target, "calls", path)

for file in [ROOT / "CLAUDE.md", *sorted(ROOT.glob("docs/**/*.md"))]:
    path = file.relative_to(ROOT).as_posix()
    add(path, file.name, path, 1, "document", node_kind="page")
    section = path
    for number, line in enumerate(file.read_text().splitlines(), 1):
        if found := re.match(r"##+ (.+)", line):
            section = f"{path}#{found.group(1)}"
            add(section, found.group(1), path, number, "document", node_kind="heading")
            link(path, section, "contains", path)
        for name in set(re.findall(r"`(\w+)`", line)):
            for script in scripts:
                if pathlib.Path(script).stem == name:
                    link(section, script, "references", path)

here = "tools/map_areas.json"
table = json.loads((ROOT / here).read_text())
notes = json.loads(options.notes.read_text()) if options.notes else {}
for name in [*table["areas"], *(n for n in notes if n not in table["areas"])]:
    area = f"area:{name}"
    row = table["areas"].get(name, {})
    add(area, f"AREA {name}", here if row else options.notes.name, 1, "document")
    if row:
        add(f"words:{name}", f"{name}: {row['words']}", here, 1, "document")
        link(f"words:{name}", area, "words_for", here)
    for target in row.get("start", []) + row.get("docs", []):
        if target not in nodes and (ROOT / target).is_file():
            add(target, pathlib.Path(target).name, target, 1, "code")
        if target not in nodes:
            raise SystemExit(f"{here}: {name} points to {target}, which is gone")
        link(area, target, "start_here" if target in row["start"] else "explained_in", here)
    for number in row.get("prs", []):
        add(f"pr:{number}", f"PR {number} {table['prs'][str(number)]}", here, 1, "document")
        link(area, f"pr:{number}", "built_in", here)
    for kind, lines in notes.get(name, {}).items():
        for line in lines:
            add(f"note:{line}", f"{kind.upper()}: {line}", options.notes.name, 1, "document")
            link(area, f"note:{line}", kind, options.notes.name)

graph = build_from_json({"nodes": list(nodes.values()), "edges": edges, "hyperedges": []}, root=str(ROOT))
options.out.parent.mkdir(exist_ok=True)
to_json(graph, cluster(graph), str(options.out), force=True)
print(f"Mapped {graph.number_of_nodes()} items and {graph.number_of_edges()} links")
