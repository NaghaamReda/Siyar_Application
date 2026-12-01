#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Siyar Al-Sahaba — Phase 05 Legacy Content Parser
Extracts structured historical entities deterministically from index.html
into canonical intermediate JSON fixtures under migration/fixtures/.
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
FIXTURES_DIR = os.path.join(PROJECT_ROOT, "migration", "fixtures")

# Classical Reference Works Catalog
REFERENCE_WORKS_CATALOG = [
    {
        "id": "ref-01",
        "title": "السِّيرة النبوية",
        "author": "ابن هشام عبد الملك (ت ٢١٨هـ)",
        "deathYear": "833",
        "deathYearAH": 218,
        "sortOrder": 1,
        "searchTokens": ["السيرة النبوية", "ابن هشام"]
    },
    {
        "id": "ref-02",
        "title": "سير أعلام النبلاء",
        "author": "شمس الدين الذهبي (ت ٧٤٨هـ)",
        "deathYear": "1348",
        "deathYearAH": 748,
        "sortOrder": 2,
        "searchTokens": ["سير أعلام النبلاء", "الذهبي"]
    },
    {
        "id": "ref-03",
        "title": "البداية والنهاية",
        "author": "ابن كثير الدمشقي (ت ٧٧٤هـ)",
        "deathYear": "1373",
        "deathYearAH": 774,
        "sortOrder": 3,
        "searchTokens": ["البداية والنهاية", "ابن كثير"]
    },
    {
        "id": "ref-04",
        "title": "الطبقات الكبرى",
        "author": "محمد بن سعد (ت ٢٣٠هـ)",
        "deathYear": "845",
        "deathYearAH": 230,
        "sortOrder": 4,
        "searchTokens": ["الطبقات الكبرى", "ابن سعد"]
    },
    {
        "id": "ref-05",
        "title": "الاستيعاب في معرفة الأصحاب",
        "author": "ابن عبد البر (ت ٤٦٣هـ)",
        "deathYear": "1071",
        "deathYearAH": 463,
        "sortOrder": 5,
        "searchTokens": ["الاستيعاب", "ابن عبد البر"]
    },
    {
        "id": "ref-06",
        "title": "الإصابة في تمييز الصحابة",
        "author": "ابن حجر العسقلاني (ت ٨٥٢هـ)",
        "deathYear": "1449",
        "deathYearAH": 852,
        "sortOrder": 6,
        "searchTokens": ["الإصابة", "ابن حجر"]
    },
    {
        "id": "ref-07",
        "title": "صحيح البخاري",
        "author": "الإمام محمد بن إسماعيل البخاري (ت ٢٥٦هـ)",
        "deathYear": "870",
        "deathYearAH": 256,
        "sortOrder": 7,
        "searchTokens": ["صحيح البخاري", "البخاري"]
    },
    {
        "id": "ref-08",
        "title": "صحيح مسلم",
        "author": "الإمام مسلم بن الحجاج (ت ٢٦١هـ)",
        "deathYear": "875",
        "deathYearAH": 261,
        "sortOrder": 8,
        "searchTokens": ["صحيح مسلم", "مسلم"]
    },
    {
        "id": "ref-09",
        "title": "جامع الترمذي",
        "author": "الإمام محمد بن عيسى الترمذي (ت ٢٧٩هـ)",
        "deathYear": "892",
        "deathYearAH": 279,
        "sortOrder": 9,
        "searchTokens": ["جامع الترمذي", "سنن الترمذي", "الترمذي"]
    },
    {
        "id": "ref-10",
        "title": "مسند الإمام أحمد",
        "author": "الإمام أحمد بن حنبل (ت ٢٤١هـ)",
        "deathYear": "855",
        "deathYearAH": 241,
        "sortOrder": 10,
        "searchTokens": ["مسند الإمام أحمد", "مسند أحمد", "أحمد بن حنبل"]
    }
]

# Canonical category metadata
CATEGORIES_METADATA = {
    "kholafa": {
        "nameAr": "الخلفاء الراشدون",
        "descriptionAr": "أئمة الهدى وخلفاء رسول الله ﷺ الراشدون",
        "sortOrder": 1
    },
    "muhajir": {
        "nameAr": "المهاجرون الأولون",
        "descriptionAr": "السابقون الأولون الذين هاجروا في سبيل الله",
        "sortOrder": 2
    },
    "ansar": {
        "nameAr": "الأنصار",
        "descriptionAr": "أهل يثرب الذين آووا ونصروا رسول الله ﷺ",
        "sortOrder": 3
    },
    "qadah": {
        "nameAr": "القادة والفرسان",
        "descriptionAr": "فرسان الإسلام وقادة الفتوح والجهاد",
        "sortOrder": 4
    },
    "ulama": {
        "nameAr": "العلماء والحفاظ",
        "descriptionAr": "فقهاء الصحابة وحفاظ القرآن ورواة الحديث",
        "sortOrder": 5
    },
    "nisaa": {
        "nameAr": "النساء",
        "descriptionAr": "أمهات المؤمنين والصحابيات الفاضلات",
        "sortOrder": 6
    }
}

DIACRITICS_REGEX = re.compile(r'[\u064B-\u065F\u0670\u0640]')
ALEF_VARIANTS_REGEX = re.compile(r'[أإآٱ]')
MULTIPLE_SPACES_REGEX = re.compile(r'\s+')

def normalize_arabic(text):
    """Exact normalization from Phase 04 / js/main.js"""
    if not text:
        return ""
    res = DIACRITICS_REGEX.sub('', text)
    res = ALEF_VARIANTS_REGEX.sub('ا', res)
    res = res.replace('ة', 'ه').replace('ى', 'ي')
    res = MULTIPLE_SPACES_REGEX.sub(' ', res)
    return res.strip().lower()

def extract_keywords(text):
    """Extracts search tokens matching Phase 04 ArabicSearchNormalizer"""
    norm = normalize_arabic(text)
    if not norm:
        return []
    tokens = [t.strip() for t in norm.split(' ') if len(t.strip()) > 1]
    # Deduplicate while preserving deterministic order
    seen = set()
    dedup = []
    for t in tokens:
        if t not in seen:
            seen.add(t)
            dedup.append(t)
    return dedup

def resolve_canonical_id(raw_id):
    """Resolves canonical and legacy ID per Phase 04 contract"""
    raw = raw_id.strip()
    if raw == "bura'a":
        return "bura-a", "bura'a"
    return raw, raw

def strip_tags_and_whitespace(text):
    """Cleans HTML tags and normalizes whitespace while preserving exact Arabic characters"""
    if not text:
        return ""
    clean = re.sub(r'<[^>]+>', '', text)
    clean = MULTIPLE_SPACES_REGEX.sub(' ', clean)
    return clean.strip()

def parse_citation(raw_text):
    """
    Parses citation into semantic fields:
    rawText, workTitle, author, context, refId.
    Preserves verbatim rawText.
    """
    cleaned_raw = MULTIPLE_SPACES_REGEX.sub(' ', raw_text).strip()
    
    # Context separation via em-dash
    if "—" in cleaned_raw:
        parts = cleaned_raw.split("—", 1)
        source_part = parts[0].strip()
        context = parts[1].strip()
    else:
        source_part = cleaned_raw
        context = None

    work_title = None
    author = None

    # Check for quotes in source_part
    quote_m = re.search(r'«([^»]+)»', source_part)
    if quote_m:
        work_title = quote_m.group(1).strip()
        remainder = source_part.replace(quote_m.group(0), '').strip()
        author_m = re.search(r'(?:ل|لل)(.*)', remainder)
        if author_m:
            author = author_m.group(1).strip()
    else:
        if " لل" in source_part or " ل" in source_part:
            parts = re.split(r'\s+(?:ل|لل)', source_part, 1)
            work_title = parts[0].strip()
            author = parts[1].strip() if len(parts) > 1 else None
        else:
            work_title = source_part

    # Deterministic mapping to one of the 10 reference works
    ref_id = None
    # For matching, strip tashkeel and punctuation
    match_haystack = re.sub(r'[\u064B-\u065F\u0670\u0640«»""\'\']', '', cleaned_raw)
    for rw in REFERENCE_WORKS_CATALOG:
        for token in rw["searchTokens"]:
            clean_token = re.sub(r'[\u064B-\u065F\u0670\u0640«»""\'\']', '', token)
            if clean_token in match_haystack:
                ref_id = rw["id"]
                break
        if ref_id:
            break

    return {
        "rawText": cleaned_raw,
        "workTitle": work_title,
        "author": author,
        "context": context,
        "refId": ref_id
    }

def parse_legacy_content():
    print(f"Reading legacy source: {INDEX_HTML_PATH}")
    with open(INDEX_HTML_PATH, "r", encoding="utf-8") as f:
        html = f.read()

    # Calculate input source hash
    source_sha256 = hashlib.sha256(html.encode("utf-8")).hexdigest()
    print(f"Source SHA256: {source_sha256}")

    # 1. Parse Cards
    card_matches = re.findall(
        r'<article class="card[^"]*"\s+data-cat="([^"]*)"[^>]*>(.*?)</article>',
        html,
        re.DOTALL
    )
    print(f"Found {len(card_matches)} card articles in HTML")

    cards_by_raw_id = {}
    cards_order = []

    for idx, (cat_str, card_body) in enumerate(card_matches, 1):
        medallion_m = re.search(r'<div class="medallion"[^>]*>(.*?)</div>', card_body, re.DOTALL)
        title_m = re.search(r'<h3[^>]*>(.*?)</h3>', card_body, re.DOTALL)
        laqab_m = re.search(r'<p class="laqab"[^>]*>(.*?)</p>', card_body, re.DOTALL)
        teaser_m = re.search(r'<p class="teaser"[^>]*>(.*?)</p>', card_body, re.DOTALL)
        btn_m = re.search(r'<button class="btn btn-card"\s+data-story="([^"]*)"', card_body, re.DOTALL)

        raw_id = btn_m.group(1).strip() if btn_m else f"unknown-{idx}"
        name = strip_tags_and_whitespace(title_m.group(1)) if title_m else ""
        laqab = strip_tags_and_whitespace(laqab_m.group(1)) if laqab_m else None
        medallion = strip_tags_and_whitespace(medallion_m.group(1)) if medallion_m else ""
        teaser = strip_tags_and_whitespace(teaser_m.group(1)) if teaser_m else ""
        category_ids = cat_str.strip().split()

        card_info = {
            "rawId": raw_id,
            "name": name,
            "laqab": laqab,
            "medallion": medallion,
            "teaser": teaser,
            "categoryIds": category_ids,
            "sortOrder": idx
        }
        cards_by_raw_id[raw_id] = card_info
        cards_order.append(raw_id)

    # 2. Parse Templates
    tpl_matches = re.findall(r'<template id="tpl-([^"]*)">(.*?)</template>', html, re.DOTALL)
    print(f"Found {len(tpl_matches)} templates in HTML")
    templates_by_raw_id = {}

    for tpl_id, content in tpl_matches:
        raw_id = tpl_id.strip()

        # Summary
        summary_m = re.search(r'<div class="story-summary"[^>]*>(.*?)</div>', content, re.DOTALL)
        summary = ""
        if summary_m:
            summary = strip_tags_and_whitespace(summary_m.group(1))

        # Sections inside story-full
        sections = []
        full_m = re.search(r'<div class="story-full"[^>]*>(.*?)</div>', content, re.DOTALL)
        if full_m:
            full_content = full_m.group(1)
            parts = re.split(r'<h4>(.*?)</h4>', full_content)
            # parts has alternating preamble, title, body, title, body...
            for i in range(1, len(parts), 2):
                sec_title = strip_tags_and_whitespace(parts[i])
                sec_body_html = parts[i + 1]
                # Extract all <p> tags and join with newline
                ps = re.findall(r'<p>(.*?)</p>', sec_body_html, re.DOTALL)
                sec_body = "\n\n".join([strip_tags_and_whitespace(p) for p in ps if strip_tags_and_whitespace(p)])
                sections.append({
                    "title": sec_title,
                    "body": sec_body
                })

        # Citations
        citations = []
        refs_m = re.search(r'<(?:section|div) class="story-refs"[^>]*>(.*?)</(?:section|div)>', content, re.DOTALL)
        if refs_m:
            refs_html = refs_m.group(1)
            items = re.findall(r'<li>(.*?)</li>', refs_html, re.DOTALL)
            for it in items:
                citations.append(parse_citation(it))

        templates_by_raw_id[raw_id] = {
            "summary": summary,
            "sections": sections,
            "citations": citations
        }

    # 3. Assemble Unified Stories
    stories = []
    all_citations_flat = []
    total_sections_count = 0
    total_citations_count = 0
    category_counts = Counter()

    for raw_id in cards_order:
        card = cards_by_raw_id[raw_id]
        tpl = templates_by_raw_id.get(raw_id)
        if not tpl:
            raise ValueError(f"CRITICAL: No matching template for card story ID '{raw_id}'")

        canonical_id, legacy_id = resolve_canonical_id(raw_id)
        norm_name = normalize_arabic(card["name"])
        keywords_source = f"{card['name']} {card['laqab'] or ''} {card['teaser']}"
        keywords = extract_keywords(keywords_source)

        story_sections = tpl["sections"]
        story_citations = tpl["citations"]
        total_sections_count += len(story_sections)
        total_citations_count += len(story_citations)

        for cat in card["categoryIds"]:
            category_counts[cat] += 1

        story_obj = {
            "id": canonical_id,
            "legacyId": legacy_id,
            "name": card["name"],
            "normalizedName": norm_name,
            "searchKeywords": keywords,
            "laqab": card["laqab"],
            "medallion": card["medallion"],
            "teaser": card["teaser"],
            "categoryIds": card["categoryIds"],
            "summary": tpl["summary"],
            "sections": story_sections,
            "citations": story_citations,
            "sortOrder": card["sortOrder"],
            "isPublished": True,
            "version": 1
        }
        stories.append(story_obj)

        for cit in story_citations:
            flat_cit = dict(cit)
            flat_cit["storyId"] = canonical_id
            flat_cit["legacyStoryId"] = legacy_id
            all_citations_flat.append(flat_cit)

    # 4. Assemble Categories
    categories = []
    for cat_id, meta in sorted(CATEGORIES_METADATA.items(), key=lambda x: x[1]["sortOrder"]):
        categories.append({
            "id": cat_id,
            "nameAr": meta["nameAr"],
            "descriptionAr": meta["descriptionAr"],
            "sortOrder": meta["sortOrder"],
            "storyCount": category_counts[cat_id],
            "isActive": True
        })

    # 5. Parse Timeline Milestones
    timeline_matches = re.findall(
        r'<li class="tl-item[^"]*".*?'
        r'<time datetime="([^"]*)">(.*?)</time>.*?'
        r'<div class="tl-body">\s*<h3>(.*?)</h3>\s*<p>(.*?)</p>\s*</div>.*?</li>',
        html,
        re.DOTALL
    )
    print(f"Found {len(timeline_matches)} timeline items")
    timeline_events = []
    for idx, (dt_str, badge, title, desc) in enumerate(timeline_matches, 1):
        # parse Year CE and Year AH
        year_ce_m = re.search(r'(\d{3,4})', dt_str)
        year_ce = int(year_ce_m.group(1)) if year_ce_m else 0
        year_ah = None
        if "هـ" in badge:
            # extract AH digits (eastern or western)
            ah_digits = re.search(r'([٠-٩\d]+)\s*هـ', badge)
            if ah_digits:
                # convert eastern Arabic digits to int if needed
                d_str = ah_digits.group(1)
                trans = str.maketrans('٠١٢٣٤٥٦٧٨٩', '0123456789')
                d_ascii = d_str.translate(trans)
                if d_ascii.isdigit():
                    year_ah = int(d_ascii)

        timeline_events.append({
            "id": f"event-{idx:02d}",
            "yearCE": year_ce,
            "yearAH": year_ah,
            "badge": strip_tags_and_whitespace(badge),
            "datetimeTag": dt_str.strip(),
            "title": strip_tags_and_whitespace(title),
            "description": strip_tags_and_whitespace(desc),
            "sortOrder": idx
        })

    # 6. Assemble Reference Works
    reference_works = []
    for rw in REFERENCE_WORKS_CATALOG:
        reference_works.append({
            "id": rw["id"],
            "title": rw["title"],
            "author": rw["author"],
            "deathYear": rw["deathYear"],
            "deathYearAH": rw["deathYearAH"],
            "sortOrder": rw["sortOrder"]
        })

    # 7. Parse Wisdom Articles
    wisdom_matches = re.findall(
        r'<article class="w-card[^"]*".*?'
        r'<span class="w-num"[^>]*>(.*?)</span>\s*'
        r'<h3>(.*?)</h3>\s*'
        r'<p>(.*?)</p>.*?</article>',
        html,
        re.DOTALL
    )
    print(f"Found {len(wisdom_matches)} wisdom articles")
    wisdom_articles = []
    for idx, (num, title, body) in enumerate(wisdom_matches, 1):
        wisdom_articles.append({
            "id": f"wisdom-{idx:02d}",
            "numberBadge": strip_tags_and_whitespace(num),
            "title": strip_tags_and_whitespace(title),
            "body": strip_tags_and_whitespace(body),
            "sortOrder": idx
        })

    # 8. Parse Quotes
    quote_matches = re.findall(
        r'<figure class="slide[^"]*">\s*<blockquote>(.*?)</blockquote>\s*<figcaption>(.*?)</figcaption>\s*</figure>',
        html,
        re.DOTALL
    )
    print(f"Found {len(quote_matches)} quotes")
    quotes = []
    for idx, (text, src) in enumerate(quote_matches, 1):
        quotes.append({
            "id": f"quote-{idx:02d}",
            "text": strip_tags_and_whitespace(text),
            "source": strip_tags_and_whitespace(src),
            "sortOrder": idx
        })

    # Save Intermediate JSON Fixtures
    os.makedirs(FIXTURES_DIR, exist_ok=True)

    fixtures = {
        "stories.json": stories,
        "categories.json": categories,
        "timeline_events.json": timeline_events,
        "reference_works.json": reference_works,
        "wisdom_articles.json": wisdom_articles,
        "quotes.json": quotes,
        "citations.json": all_citations_flat
    }

    manifest = {
        "sourceFile": "index.html",
        "sourceSha256": source_sha256,
        "fixtures": {}
    }

    print("\nWriting JSON fixtures to:", FIXTURES_DIR)
    for filename, data in fixtures.items():
        file_path = os.path.join(FIXTURES_DIR, filename)
        content_json = json.dumps(data, ensure_ascii=False, indent=2) + "\n"
        with open(file_path, "w", encoding="utf-8", newline='\n') as out_f:
            out_f.write(content_json)
        with open(file_path, "rb") as in_f:
            file_sha256 = hashlib.sha256(in_f.read()).hexdigest()
        manifest["fixtures"][filename] = {
            "recordCount": len(data),
            "sha256": file_sha256
        }
        print(f"  -> {filename}: {len(data)} records (SHA256: {file_sha256[:12]}...)")

    manifest_path = os.path.join(FIXTURES_DIR, "manifest.json")
    with open(manifest_path, "w", encoding="utf-8", newline='\n') as mf:
        json.dump(manifest, mf, ensure_ascii=False, indent=2)
        mf.write("\n")

    print("\nExtraction Summary:")
    print(f"  Stories:          {len(stories)}")
    print(f"  Story Sections:   {total_sections_count}")
    print(f"  Story Citations:  {total_citations_count}")
    print(f"  Categories:       {len(categories)}")
    print(f"  Category Tags:    {sum(category_counts.values())}")
    print(f"  Timeline Events:  {len(timeline_events)}")
    print(f"  Reference Works:  {len(reference_works)}")
    print(f"  Wisdom Articles:  {len(wisdom_articles)}")
    print(f"  Quotes:           {len(quotes)}")
    print("\nParser execution finished successfully.")

if __name__ == "__main__":
    parse_legacy_content()
