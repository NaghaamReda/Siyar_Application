#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Siyar Al-Sahaba — Phase 05 Strict Migration Validator
Performs comprehensive fail-closed validation of intermediate JSON fixtures:
- Inventory counts
- Referential integrity
- Verbatim citation and content integrity
- Canonical and legacy ID resolution
- Source file immutability and cryptographic determinism
"""

import os
import re
import sys
import json
import hashlib
from collections import Counter

sys.stdout.reconfigure(encoding='utf-8')

PROJECT_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
INDEX_HTML_PATH = os.path.join(PROJECT_ROOT, "index.html")
CSS_PATH = os.path.join(PROJECT_ROOT, "css", "style.css")
JS_PATH = os.path.join(PROJECT_ROOT, "js", "main.js")
FIXTURES_DIR = os.path.join(PROJECT_ROOT, "migration", "fixtures")

# Expected targets
EXPECTED_INVENTORY = {
    "stories": 127,
    "citations": 344,
    "categories": 6,
    "category_tags": 217,
    "timeline_events": 14,
    "reference_works": 10,
    "wisdom_articles": 3,
    "quotes": 3,
    "observed_sections": 425
}

VALID_CATEGORIES = {"kholafa", "muhajir", "ansar", "qadah", "ulama", "nisaa"}

EXPECTED_SOURCE_HASHES = {
    "index.html": "fe66fbb912fbb3fcd2a1e579c2e0c106439f34ca76d72a5859e3578c1a448abd",
    "css/style.css": "0a4c037009a9183f5a2a5dbcd65fb61712a84c0becdd7caf1215b611ccd470ea",
    "js/main.js": "460a13f7de9b8429d2b12a5b32896a058dd619165590ca46dfd2536c1354e9de"
}

class ValidationError(Exception):
    pass

def load_json_fixture(filename):
    path = os.path.join(FIXTURES_DIR, filename)
    if not os.path.exists(path):
        raise ValidationError(f"Missing fixture file: {path}")
    with open(path, "r", encoding="utf-8") as f:
        return json.load(f)

def run_validation():
    print("=" * 70)
    print("SIYAR AL-SAHABA — PHASE 05 STRICT DATA MIGRATION VALIDATION")
    print("=" * 70)

    # 1. Source Files Cryptographic Check
    print("\n[CHECK 1/7] Legacy Source Files Immutability Check")
    for rel_path, expected_sha in EXPECTED_SOURCE_HASHES.items():
        abs_path = os.path.join(PROJECT_ROOT, rel_path)
        with open(abs_path, "rb") as f:
            actual_sha = hashlib.sha256(f.read()).hexdigest()
        if actual_sha != expected_sha:
            raise ValidationError(
                f"FATAL: Source file '{rel_path}' hash changed!\nExpected: {expected_sha}\nActual:   {actual_sha}"
            )
        print(f"  [PASS] {rel_path} SHA256 verified ({actual_sha[:16]}...)")

    # 2. Load Fixtures
    print("\n[CHECK 2/7] Intermediate JSON Fixtures Loading")
    stories = load_json_fixture("stories.json")
    categories = load_json_fixture("categories.json")
    timeline_events = load_json_fixture("timeline_events.json")
    reference_works = load_json_fixture("reference_works.json")
    wisdom_articles = load_json_fixture("wisdom_articles.json")
    quotes = load_json_fixture("quotes.json")
    citations = load_json_fixture("citations.json")
    print("  [PASS] All 7 intermediate JSON fixtures loaded successfully.")

    # 3. Inventory Validation
    print("\n[CHECK 3/7] Source Inventory Count Targets")
    extracted_counts = {
        "stories": len(stories),
        "citations": len(citations),
        "categories": len(categories),
        "category_tags": sum(len(s.get("categoryIds", [])) for s in stories),
        "timeline_events": len(timeline_events),
        "reference_works": len(reference_works),
        "wisdom_articles": len(wisdom_articles),
        "quotes": len(quotes),
        "observed_sections": sum(len(s.get("sections", [])) for s in stories)
    }

    for key, expected_val in EXPECTED_INVENTORY.items():
        actual_val = extracted_counts[key]
        if actual_val != expected_val:
            raise ValidationError(
                f"Inventory count mismatch for '{key}': expected {expected_val}, got {actual_val}."
            )
        print(f"  [PASS] {key.replace('_', ' ').title():<20}: {actual_val} / {expected_val}")

    # Also verify embedded citations count matches citations.json
    embedded_citations_count = sum(len(s.get("citations", [])) for s in stories)
    if embedded_citations_count != len(citations):
        raise ValidationError(
            f"Embedded citations ({embedded_citations_count}) != standalone citations ({len(citations)})"
        )
    print(f"  [PASS] Embedded vs Flat Citations: {embedded_citations_count} / {len(citations)}")

    # 4. Canonical and Legacy ID Resolution
    print("\n[CHECK 4/7] Canonical & Legacy Identifier Integrity")
    story_ids = [s["id"] for s in stories]
    if len(story_ids) != len(set(story_ids)):
        duplicates = [sid for sid, cnt in Counter(story_ids).items() if cnt > 1]
        raise ValidationError(f"Duplicate canonical story IDs found: {duplicates}")

    # Verify bura-a canonical and bura'a legacy
    bura = next((s for s in stories if s["id"] == "bura-a"), None)
    if not bura:
        raise ValidationError("Canonical story 'bura-a' not found!")
    if bura.get("legacyId") != "bura'a":
        raise ValidationError(f"bura-a legacyId expected 'bura\'a', got '{bura.get('legacyId')}'")
    print("  [PASS] Canonical ID 'bura-a' with legacyId 'bura\\'a' verified.")

    # Verify all other 126 stories have id == legacyId
    for s in stories:
        if s["id"] != "bura-a":
            if s["id"] != s.get("legacyId"):
                raise ValidationError(f"Story {s['id']} has mismatching legacyId '{s.get('legacyId')}'")
    print("  [PASS] All 127 story IDs are unique, deterministic, and mapped.")

    # 5. Referential Integrity
    print("\n[CHECK 5/7] Referential Integrity & Relationship Validation")
    valid_story_ids = set(story_ids)
    valid_ref_ids = {rw["id"] for rw in reference_works}

    # Citations referential integrity
    for idx, cit in enumerate(citations):
        if cit["storyId"] not in valid_story_ids:
            raise ValidationError(f"Citation #{idx} references unknown storyId '{cit['storyId']}'")
        if cit.get("refId") and cit["refId"] not in valid_ref_ids:
            raise ValidationError(f"Citation #{idx} references unknown refId '{cit['refId']}'")

    print(f"  [PASS] All 344 citations link to valid stories and reference works.")

    # Category relationships
    category_id_set = {c["id"] for c in categories}
    if category_id_set != VALID_CATEGORIES:
        raise ValidationError(f"Category IDs mismatch! Expected: {VALID_CATEGORIES}, got: {category_id_set}")

    for s in stories:
        for cat in s.get("categoryIds", []):
            if cat not in VALID_CATEGORIES:
                raise ValidationError(f"Story '{s['id']}' has invalid category tag '{cat}'")

    # Verify category storyCount matches actual
    actual_cat_counts = Counter()
    for s in stories:
        for cat in s["categoryIds"]:
            actual_cat_counts[cat] += 1

    for c in categories:
        if c["storyCount"] != actual_cat_counts[c["id"]]:
            raise ValidationError(
                f"Category '{c['id']}' storyCount mismatch: catalog says {c['storyCount']}, actual is {actual_cat_counts[c['id']]}"
            )
    print("  [PASS] All 217 category tags reference valid categories with exact matching counts.")

    # 6. Content Integrity & Known Edge Cases
    print("\n[CHECK 6/7] Content Integrity & Known Edge Cases")
    with open(INDEX_HTML_PATH, "r", encoding="utf-8") as f:
        html = f.read()

    # Build raw HTML template map
    raw_templates = re.findall(r'<template id="tpl-([^"]*)">(.*?)</template>', html, re.DOTALL)
    html_templates = {}
    for tid, content in raw_templates:
        refs_m = re.search(r'<(?:section|div) class="story-refs"[^>]*>(.*?)</(?:section|div)>', content, re.DOTALL)
        ref_items = []
        if refs_m:
            raw_items = re.findall(r'<li>(.*?)</li>', refs_m.group(1), re.DOTALL)
            ref_items = [re.sub(r'\s+', ' ', it).strip() for it in raw_items]

        # Extract sections
        full_m = re.search(r'<div class="story-full"[^>]*>(.*?)</div>', content, re.DOTALL)
        sections = []
        if full_m:
            parts = re.split(r'<h4>(.*?)</h4>', full_m.group(1))
            for i in range(1, len(parts), 2):
                sec_title = re.sub(r'<[^>]+>', '', parts[i])
                sec_title = re.sub(r'\s+', ' ', sec_title).strip()
                sec_body_html = parts[i + 1]
                ps = re.findall(r'<p>(.*?)</p>', sec_body_html, re.DOTALL)
                sec_body = "\n\n".join([re.sub(r'\s+', ' ', re.sub(r'<[^>]+>', '', p)).strip() for p in ps if p.strip()])
                sections.append({"title": sec_title, "body": sec_body})

        html_templates[tid.strip()] = {
            "citations": ref_items,
            "sections": sections
        }

    # Verify story-by-story citations and sections
    total_verified_citations = 0
    total_verified_sections = 0
    for s in stories:
        legacy_id = s.get("legacyId") or s["id"]
        if legacy_id not in html_templates:
            raise ValidationError(f"Missing HTML template for story '{s['id']}' (legacyId: {legacy_id})")

        html_tpl = html_templates[legacy_id]

        # Check citations
        html_cits = html_tpl["citations"]
        story_cits = [c["rawText"] for c in s.get("citations", [])]
        if len(html_cits) != len(story_cits):
            raise ValidationError(
                f"Story '{s['id']}' citation count mismatch: HTML has {len(html_cits)}, story has {len(story_cits)}"
            )
        for idx, (hc, sc) in enumerate(zip(html_cits, story_cits)):
            if hc != sc:
                raise ValidationError(
                    f"Story '{s['id']}' citation #{idx} text mismatch:\nHTML:  '{hc}'\nStory: '{sc}'"
                )
            total_verified_citations += 1

        # Check sections
        html_secs = html_tpl["sections"]
        story_secs = s.get("sections", [])
        if len(html_secs) != len(story_secs):
            raise ValidationError(
                f"Story '{s['id']}' section count mismatch: HTML has {len(html_secs)}, story has {len(story_secs)}"
            )
        for idx, (hs, ss) in enumerate(zip(html_secs, story_secs)):
            if hs["title"] != ss["title"] or hs["body"] != ss["body"]:
                raise ValidationError(
                    f"Story '{s['id']}' section #{idx} content mismatch:\nHTML:  {hs}\nStory: {ss}"
                )
            total_verified_sections += 1

    print(f"  [PASS] Verbatim 1-to-1 matching for all {total_verified_citations} citations verified against source HTML.")
    print(f"  [PASS] Verbatim 1-to-1 matching for all {total_verified_sections} sections verified against source HTML.")

    # Known edge cases:
    # 1. Abu Bakr and Abu Ubaida duplicate laqab: "أمينُ هذه الأمة"
    abu_bakr = next(s for s in stories if s["id"] == "abu-bakr")
    abu_obayda = next(s for s in stories if s["id"] == "abu-obayda")
    if abu_bakr["laqab"] != "أمينُ هذه الأمة" or abu_obayda["laqab"] != "أمينُ هذه الأمة":
        raise ValidationError("Edge case failure: Duplicate laqab 'أمينُ هذه الأمة' not preserved!")
    print("  [PASS] Edge case: Duplicate laqab 'أمينُ هذه الأمة' preserved.")

    # 2. Ayyash typo in name: "عيااش بن أبي ربيعة"
    ayyash = next(s for s in stories if s["id"] == "ayyash")
    if "عيااش" not in ayyash["name"]:
        raise ValidationError("Edge case failure: 'ayyash' spelling not preserved!")
    print("  [PASS] Edge case: 'ayyash' double-alif spelling preserved.")

    # 3. Umm Hani: "عمةُ رسول الله ﷺ"
    umm_hani = next(s for s in stories if s["id"] == "umm-hani")
    if umm_hani["laqab"] != "عمةُ رسول الله ﷺ":
        raise ValidationError("Edge case failure: 'umm-hani' laqab not preserved!")
    print("  [PASS] Edge case: 'umm-hani' laqab preserved.")

    # 4. Khwla ID: card #67 has id "khwla"
    khwla = next(s for s in stories if s["id"] == "khwla")
    khawla_thalaba = next(s for s in stories if s["id"] == "khawla-thalaba")
    if not khwla or not khawla_thalaba:
        raise ValidationError("Edge case failure: 'khwla' and 'khawla-thalaba' IDs not preserved!")
    print("  [PASS] Edge case: 'khwla' and 'khawla-thalaba' IDs preserved.")

    # 5. Naim Masud: ansar category
    naim = next(s for s in stories if s["id"] == "naim-masud")
    if "ansar" not in naim["categoryIds"]:
        raise ValidationError("Edge case failure: 'naim-masud' ansar category not preserved!")
    print("  [PASS] Edge case: 'naim-masud' category association preserved.")

    # 7. Reproducibility & Determinism Check
    print("\n[CHECK 7/7] Cryptographic Determinism Check")
    # Verify manifest hashes match current fixture file hashes
    manifest = load_json_fixture("manifest.json")
    for filename, info in manifest["fixtures"].items():
        file_path = os.path.join(FIXTURES_DIR, filename)
        with open(file_path, "rb") as f:
            current_sha = hashlib.sha256(f.read()).hexdigest()
        if current_sha != info["sha256"]:
            raise ValidationError(
                f"Determinism check failure for {filename}!\nManifest SHA: {info['sha256']}\nCurrent SHA:  {current_sha}"
            )
        print(f"  [PASS] {filename} SHA256 checksum confirmed ({current_sha[:16]}...)")

    print("\n" + "=" * 70)
    print("ALL VALIDATION CHECKS PASSED: DATA MIGRATION FIXTURES ARE VALID")
    print("=" * 70)
    return True

if __name__ == "__main__":
    try:
        run_validation()
        sys.exit(0)
    except Exception as e:
        print(f"\n[VALIDATION FAILED] {e}")
        sys.exit(1)
