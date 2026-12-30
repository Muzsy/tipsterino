#!/usr/bin/env python3
"""Builds the public legal pages of tipsterino.hu into build/site.

The pages in site/pages/en are English and use site/layout.en.html.

The details of the operator come from site/operator.json, which is not in git.
See docs/setup/website.md.
"""

import argparse
import html
import json
import re
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SITE = ROOT / "site"
OPTIONAL = {"OPERATOR_REGISTRATION"}
# "true" where the membership can be bought: the pages are about it only there.
SWITCHES = {"MEMBERSHIP"}
LABELS = {
    "OPERATOR_NAME": "üzemeltető neve",
    "OPERATOR_ADDRESS": "üzemeltető címe",
    "OPERATOR_REGISTRATION": "nyilvántartási szám, adószám",
    "CONTACT_EMAIL": "kapcsolati e-mail-cím",
    "EMAIL_PROVIDER": "levélküldő szolgáltató neve és országa",
    "HOSTING_PROVIDER": "a szervert (VPS) adó szolgáltató neve, címe, elérhetősége",
    "EFFECTIVE_DATE": "hatálybalépés napja",
}
LABELS_EN = {
    "OPERATOR_NAME": "name of the operator",
    "OPERATOR_ADDRESS": "address of the operator",
    "OPERATOR_REGISTRATION": "registration number, tax number",
    "CONTACT_EMAIL": "contact email address",
    "EMAIL_PROVIDER": "email provider and its country",
    "HOSTING_PROVIDER": "hosting provider (VPS), address, contact",
    "EFFECTIVE_DATE": "effective date",
}
# English wording of a detail, where the Hungarian one does not do.
ENGLISH = {"OPERATOR_REGISTRATION_EN", "HOSTING_PROVIDER_EN", "EFFECTIVE_DATE_EN"}
MONTHS = (
    "január február március április május június július augusztus szeptember október"
    " november december"
).split()
MONTHS_EN = (
    "January February March April May June July August September October November December"
).split()


def english(values: dict[str, str], preview: bool) -> dict[str, str]:
    """The details as the English pages show them."""
    result = dict(values)
    for key in ENGLISH:
        if values.get(key):
            result[key.removesuffix("_EN")] = values[key]
    # Before the launch there is a sentence in place of the date.
    date = values.get("EFFECTIVE_DATE")
    if date and not values.get("EFFECTIVE_DATE_EN"):
        match = re.fullmatch(r"(\d{4})\. (\w+) (\d{1,2})\.", date)
        if match and match[2] in MONTHS:
            result["EFFECTIVE_DATE"] = f"{match[3]} {MONTHS_EN[MONTHS.index(match[2])]} {match[1]}"
        elif preview:
            result["EFFECTIVE_DATE"] = ""
        else:
            raise ValueError(
                "EFFECTIVE_DATE is not a date like 2027. január 15., so EFFECTIVE_DATE_EN is needed"
            )
    return result


def choose(page: str, values: dict[str, str]) -> str:
    """Keeps {{#KEY}}…{{/KEY}} where the switch is on, {{^KEY}}…{{/KEY}} where off."""
    for key in SWITCHES:
        is_on = values.get(key) == "true"
        for mark, is_kept in (("#", is_on), ("^", not is_on)):
            page = re.sub(
                r"\{\{" + re.escape(mark) + key + r"\}\}\n?(.*?)\{\{/" + key + r"\}\}(\n(?=\s*<)|)",
                lambda match, is_kept=is_kept: match[1] if is_kept else "",
                page,
                flags=re.DOTALL,
            )
    return page


def fill(page: str, values: dict[str, str], labels: dict[str, str], preview: bool) -> str:
    for key, label in labels.items():
        token = "{{" + key + "}}"
        value = values.get(key, "")
        if value:
            page = page.replace(token, html.escape(value))
        elif key in OPTIONAL:
            page = re.sub(r"[^\n]*data-optional[^\n]*" + re.escape(token) + r"[^\n]*\n", "", page)
        elif preview:
            page = re.sub(r'href="mailto:' + re.escape(token) + r'[^"]*"', 'href="#"', page)
            page = page.replace(token, f"<mark>[{label}]</mark>")
    return page.replace(" data-optional", "")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--preview", action="store_true", help="allow missing details and highlight them"
    )
    args = parser.parse_args()

    source = SITE / "operator.json"
    values = json.loads(source.read_text("utf-8")) if source.exists() else {}
    values = {key: str(value).strip() for key, value in values.items()}
    if unknown := values.keys() - LABELS.keys() - SWITCHES - ENGLISH:
        print(f"Unknown keys in site/operator.json: {', '.join(sorted(unknown))}", file=sys.stderr)
        return 1
    # A seller has to be identified in full.
    optional = set() if values.get("MEMBERSHIP") == "true" else OPTIONAL
    missing = [key for key in LABELS if key not in optional and not values.get(key)]
    if missing and not args.preview:
        print(f"Missing from site/operator.json: {', '.join(missing)}", file=sys.stderr)
        return 1

    try:
        values_en = english(values, args.preview)
    except ValueError as error:
        print(error, file=sys.stderr)
        return 1

    layouts = {
        False: (SITE / "layout.html").read_text("utf-8"),
        True: (SITE / "layout.en.html").read_text("utf-8"),
    }
    style = (SITE / "style.css").read_text("utf-8").strip()
    # A preview must never be mistaken for the pages to upload.
    target = ROOT / "build" / ("site-preview" if args.preview else "site")
    shutil.rmtree(target, ignore_errors=True)
    for path in sorted((SITE / "pages").rglob("*.html")):
        name = path.relative_to(SITE / "pages").with_suffix("")
        is_english = name.parts[0] == "en"
        first, content = path.read_text("utf-8").split("\n", 1)
        title = first.removeprefix("<!-- title: ").removesuffix(" -->")
        page = (
            layouts[is_english]
            .replace("{{PAGE_TITLE}}", title)
            .replace("{{STYLE}}", style)
            .replace("{{CONTENT}}", choose(content, values).strip())
        )
        page = fill(
            page,
            values_en if is_english else values,
            LABELS_EN if is_english else LABELS,
            args.preview,
        )
        if left := re.findall(r"\{\{[^}]+\}\}", page):
            print(f"{name}: unknown placeholder {left[0]}", file=sys.stderr)
            return 1
        folder = target / name
        folder.mkdir(parents=True, exist_ok=True)
        (folder / "index.html").write_text(page, "utf-8")
    print(target.relative_to(ROOT))
    return 0


if __name__ == "__main__":
    sys.exit(main())
