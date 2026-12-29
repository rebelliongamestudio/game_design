"""Tests of generate.py's tables: the rebuild from the prompt library, and the
canvas each entry names. Nothing here talks to ComfyUI.
    python3 -m pytest -q assets/imagegen/test_generate.py
"""
import csv
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import generate as gen  # noqa: E402

LIBRARY = """
#### `C-01` 国王 · The King
```
[S] a gaunt king
on a throne [C-PORTRAIT]
```

| `[C-PORTRAIT]` | 人物立绘 | `words of the library` |

| `T-01` | 草地 | `short grass` |
"""


def _canvas() -> dict:
    return json.loads((HERE / "canvas.json").read_text(encoding="utf-8"))


def test_a_rebuild_writes_the_entries_and_leaves_the_canvas_fragments_alone(tmp_path, monkeypatch):
    (tmp_path / "library.md").write_text(LIBRARY, encoding="utf-8")
    fragments = '{"C-PORTRAIT": "its own words", "C-GLYPH": "named by no library entry"}\n'
    (tmp_path / "canvas.json").write_text(fragments, encoding="utf-8")
    monkeypatch.setattr(gen, "HERE", tmp_path)
    monkeypatch.setattr(gen, "LIBRARY", tmp_path / "library.md")
    monkeypatch.setattr(gen, "PROMPTS_CSV", tmp_path / "prompts.csv")

    gen.build_csv()

    assert (tmp_path / "canvas.json").read_text(encoding="utf-8") == fragments
    written = (tmp_path / "prompts.csv").read_bytes()
    assert b"\r" not in written, "the repository's line ending"
    rows = list(csv.DictReader(written.decode("utf-8").splitlines()))
    assert [(r["id"], r["canvas"], r["subject"]) for r in rows] == [
        ("C-01", "C-PORTRAIT", "a gaunt king on a throne"), ("T-01", "C-TILE", "short grass")]


def test_every_canvas_an_entry_names_has_its_words():
    canvas = _canvas()
    unknown = {}
    for sheet in sorted(HERE.glob("*prompts.csv")):
        with sheet.open(encoding="utf-8") as f:
            for row in csv.DictReader(f):
                if row.get("canvas") and row["canvas"] not in canvas:
                    unknown[f"{sheet.name} {row['id']}"] = row["canvas"]
    assert not unknown


def test_the_application_icon_assembles():
    row = next(r for r in gen.load_rows("app_icon_prompts.csv") if r["id"] == "X-01")
    prompt = gen.assemble(row, _canvas(), "STYLE")
    assert prompt.startswith("STYLE, a large burnished gold royal crown")
    assert prompt.endswith(_canvas()["C-APPICON"])
