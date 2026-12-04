#!/usr/bin/env python3
"""Summarize Unity Test Framework / NUnit result XML and exit non-zero on failures.

Unity's Test Framework writes NUnit-style XML (see Test Framework 1.4.6
command-line docs). Unity does not document a stable process exit code, so this
script is the pass/fail source of truth for the starter kit scripts.
"""
from __future__ import annotations

import argparse
import sys
import xml.etree.ElementTree as ET
from pathlib import Path


def _int(el, *names: str) -> int:
    if el is None:
        return 0
    for name in names:
        raw = el.get(name)
        if raw not in (None, ""):
            try:
                return int(float(raw))
            except ValueError:
                return 0
    return 0


def parse_file(path: Path) -> dict:
    tree = ET.parse(path)
    root = tree.getroot()
    # NUnit 3: <test-run ...>  Older / some Unity outputs: <test-results ...>
    totals = {
        "file": str(path),
        "total": 0,
        "passed": 0,
        "failed": 0,
        "skipped": 0,
        "inconclusive": 0,
        "failures": [],
    }

    if root.tag in {"test-run", "test-results"}:
        totals["total"] = _int(root, "total", "total-count")
        totals["passed"] = _int(root, "passed", "passed-count")
        totals["failed"] = _int(root, "failed", "failures")
        totals["skipped"] = _int(root, "skipped", "ignored", "skipped-count")
        totals["inconclusive"] = _int(root, "inconclusive")

    cases = list(root.iter("test-case"))
    if totals["total"] == 0:
        totals["total"] = len(cases)

    if cases and totals["passed"] + totals["failed"] + totals["skipped"] + totals["inconclusive"] == 0:
        # Count from cases when the root has no counters.
        for case in cases:
            result = (case.get("result") or case.get("success") or "").lower()
            if result in {"passed", "success", "true"}:
                totals["passed"] += 1
            elif result in {"failed", "failure", "false", "error"}:
                totals["failed"] += 1
            elif result in {"skipped", "ignored"}:
                totals["skipped"] += 1
            elif result == "inconclusive":
                totals["inconclusive"] += 1

    for case in cases:
        result = (case.get("result") or "").lower()
        success = (case.get("success") or "").lower()
        failed = result in {"failed", "failure", "error"} or success == "false"
        if not failed:
            continue
        name = case.get("fullname") or case.get("name") or "(unnamed test)"
        message = ""
        stack = ""
        for child in case.iter():
            tag = child.tag.lower()
            if tag.endswith("message") and child.text and not message:
                message = child.text.strip()
            elif tag.endswith("stack-trace") or tag.endswith("stacktrace"):
                if child.text and not stack:
                    stack = child.text.strip()
        totals["failures"].append({"name": name, "message": message, "stack": stack})

    if totals["failed"] < len(totals["failures"]):
        totals["failed"] = len(totals["failures"])
    return totals


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description="Summarize Unity/NUnit test result XML.")
    parser.add_argument("xml", nargs="+", help="Path(s) to *-results.xml")
    args = parser.parse_args(argv)

    grand = {"total": 0, "passed": 0, "failed": 0, "skipped": 0, "inconclusive": 0}
    any_missing = False
    any_empty = False

    for raw in args.xml:
        path = Path(raw)
        if not path.is_file():
            print(f"ERROR: result file not found: {path}", file=sys.stderr)
            any_missing = True
            continue
        try:
            totals = parse_file(path)
        except ET.ParseError as exc:
            print(f"ERROR: invalid XML in {path}: {exc}", file=sys.stderr)
            any_missing = True
            continue
        print(f"== {path} ==")
        print(
            "  total={total} passed={passed} failed={failed} skipped={skipped} inconclusive={inconclusive}".format(
                **totals
            )
        )
        if totals["total"] == 0:
            print("  WARNING: no tests were recorded in this file.")
            any_empty = True
        for fail in totals["failures"]:
            print(f"  FAIL: {fail['name']}")
            if fail["message"]:
                print(f"         {fail['message']}")
            if fail["stack"]:
                first = fail["stack"].splitlines()[0]
                print(f"         {first}")
        for key in grand:
            grand[key] += totals[key]

    print("-- summary --")
    print(
        "total={total} passed={passed} failed={failed} skipped={skipped} inconclusive={inconclusive}".format(
            **grand
        )
    )

    if any_missing:
        return 2
    if grand["failed"] > 0:
        return 1
    if any_empty and grand["passed"] == 0:
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
