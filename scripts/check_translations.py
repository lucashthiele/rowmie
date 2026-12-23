#!/usr/bin/env python3
"""Fails when a text of the app is not ready in both languages (English and pt-BR).

Usage: scripts/check_translations.py [--build <derived data path>]

Checks that:
  - every text in the String Catalog has a finished pt-BR translation, with the same placeholders as the English one;
  - no Portuguese is left in the code (keys are written in English);
  - with --build, the Catalog has every text the last iOS build extracted from the code, and none that is gone.

Texts that are the same in every language ("bpm") are marked "shouldTranslate": false in the Catalog.
A line that needs Portuguese on purpose, such as recognizing old saved data, ends with `// pt-legacy`.
"""
import argparse
import collections
import json
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
CATALOG = ROOT / "rowmie/Localizable.xcstrings"
SOURCES = ["rowmie", "rowmie Watch"]
PLACEHOLDER = re.compile(r"%(?:(\d+)\$)?(#@\w+@|arg|lld|lf|@|%)")
STRING = re.compile(r'"((?:[^"\\]|\\.)*)"')
PORTUGUESE = re.compile(
    r"[ãõáéíóúâêôàç]"
    r"|\b(Treinos?|Planos?|Semanas?|Remadora|Bloco|Alvo|Descanso|Hoje|Ajustes|Dados|Salvar|Cancelar|Tiros?|Rodagem"
    r"|Intervalos|Aquecimento|Trabalho|Peso|Idade|Nenhuma?|dias?|semanas?|anos|vezes|prova|para|com|sem|não)\b", re.I)


def placeholders(text):
    """Placeholders by argument, so a translation may reorder them."""
    found, position = collections.Counter(), 0
    for number, kind in PLACEHOLDER.findall(text):
        if kind == "%":
            continue
        position += 1
        found[(int(number) if number else position, "lld" if kind.startswith("#@") else kind)] += 1
    return found


def units(localization):
    """Every (state, value) of a translation, plural forms included."""
    if "stringUnit" in localization:
        yield localization["stringUnit"]["state"], localization["stringUnit"]["value"]
    for forms in localization.get("variations", {}).values():
        for form in forms.values():
            yield from units(form)


def check_catalog(strings):
    for key, entry in strings.items():
        if entry.get("shouldTranslate") is False:
            continue
        portuguese = entry.get("localizations", {}).get("pt-BR")
        if not portuguese:
            yield f'missing pt-BR: "{key}"'
            continue
        for language, localization in entry["localizations"].items():
            for state, value in units(localization):
                # Xcode fills in the English itself, as "new".
                if (state != "translated" and language != "en") or not value.strip():
                    yield f'{language} not finished: "{key}"'
                elif placeholders(value) != placeholders(key):
                    yield f'{language} has different placeholders: "{key}" / "{value}"'
            for name, substitution in localization.get("substitutions", {}).items():
                for state, value in units(substitution):
                    if state != "translated" or "%arg" not in value:
                        yield f'{language} plural "{name}" not finished: "{key}"'


def check_code():
    for folder in SOURCES:
        for path in sorted((ROOT / folder).rglob("*.swift")):
            for number, line in enumerate(path.read_text().splitlines(), 1):
                if line.lstrip().startswith("//") or line.rstrip().endswith("// pt-legacy"):
                    continue
                for text in STRING.findall(line):
                    if PORTUGUESE.search(text):
                        yield f'{path.relative_to(ROOT)}:{number}: Portuguese in the code: "{text}"'


def check_build(strings, derived):
    folder = derived / "Build/Intermediates.noindex/rowmie.build/Debug-iphonesimulator/rowmie.build"
    extracted = sorted(folder.rglob("*.stringsdata"))
    if not extracted:
        yield f"no extracted texts in {folder}: build the iOS app first"
        return
    with tempfile.TemporaryDirectory() as temporary:
        copy = pathlib.Path(temporary) / CATALOG.name
        shutil.copy(CATALOG, copy)
        arguments = [part for file in extracted for part in ("--stringsdata", str(file))]
        subprocess.run(["xcrun", "xcstringstool", "sync", str(copy), *arguments], check=True)
        synced = json.loads(copy.read_text())["strings"]
    for key in synced.keys() - strings.keys():
        yield f'not in the Catalog: "{key}"'
    for key in strings:
        if key not in synced or synced[key].get("extractionState") == "stale":
            yield f'no longer used in the code: "{key}"'


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--build", type=pathlib.Path, help="derived data path of an iOS build")
    arguments = parser.parse_args()
    strings = json.loads(CATALOG.read_text())["strings"]
    problems = [*check_catalog(strings), *check_code()]
    if arguments.build:
        problems += check_build(strings, arguments.build)
    for problem in problems:
        print(problem)
    print(f"{len(strings)} texts, {len(problems)} problems.")
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
