#!/usr/bin/env python3
"""Compare offline English-Chinese dictionary sources on a pinned review set."""

from __future__ import annotations

import argparse
import csv
import gzip
import hashlib
import json
import sqlite3
import sys
import unicodedata
from dataclasses import dataclass
from pathlib import Path
from typing import Dict, Iterable, List, Mapping, Optional, Sequence, Set, Tuple


@dataclass(frozen=True)
class ReviewCase:
    query: str
    expected_headword: str
    category: str
    acceptable_first_gloss_terms: Sequence[str]


@dataclass(frozen=True)
class SourceRecord:
    headword: str
    glosses: Sequence[str]
    query_present: bool


def normalized_text(value: str) -> str:
    return " ".join(unicodedata.normalize("NFKC", value).casefold().split())


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def unique_preserving_order(values: Iterable[str]) -> List[str]:
    result: List[str] = []
    seen = set()
    for value in values:
        cleaned = " ".join(value.split())
        if cleaned and cleaned not in seen:
            result.append(cleaned)
            seen.add(cleaned)
    return result


def load_review_cases(path: Path) -> List[ReviewCase]:
    document = json.loads(path.read_text(encoding="utf-8"))
    cases = [
        ReviewCase(
            query=item["query"],
            expected_headword=item.get("expected_headword", item["query"]),
            category=item["category"],
            acceptable_first_gloss_terms=item[
                "acceptable_first_gloss_terms"
            ],
        )
        for item in document["cases"]
    ]
    normalized_queries = [normalized_text(case.query) for case in cases]
    if len(normalized_queries) != len(set(normalized_queries)):
        raise ValueError("review cases contain duplicate queries")
    for case in cases:
        if not case.acceptable_first_gloss_terms:
            raise ValueError(f"{case.query}: expected at least one gloss term")
    return cases


def load_freedict(
    database_path: Path,
    cases: Sequence[ReviewCase],
    prioritize_common_senses: bool = False,
) -> Dict[str, SourceRecord]:
    database = sqlite3.connect(f"file:{database_path}?mode=ro", uri=True)
    records: Dict[str, SourceRecord] = {}
    try:
        for case in cases:
            query = normalized_text(case.query)
            row = database.execute(
                """
                SELECT id, headword
                FROM entries
                WHERE normalized_headword = ?
                """,
                (query,),
            ).fetchone()
            query_present = row is not None
            if row is None:
                row = database.execute(
                    """
                    SELECT e.id, e.headword
                    FROM forms f
                    JOIN entries e ON e.id = f.entry_id
                    WHERE f.normalized_form = ?
                    """,
                    (query,),
                ).fetchone()
                query_present = row is not None
            if row is None and case.expected_headword != case.query:
                row = database.execute(
                    """
                    SELECT id, headword
                    FROM entries
                    WHERE normalized_headword = ?
                    """,
                    (normalized_text(case.expected_headword),),
                ).fetchone()
            if row is None:
                continue
            senses = list(
                database.execute(
                    """
                    SELECT chinese_gloss, part_of_speech
                    FROM senses
                    WHERE entry_id = ?
                    ORDER BY position
                    """,
                    (row[0],),
                )
            )
            if prioritize_common_senses:
                senses.sort(
                    key=lambda value: value[1].casefold() == "proper noun"
                )
            glosses = [value[0] for value in senses]
            records[query] = SourceRecord(
                headword=row[1],
                glosses=unique_preserving_order(glosses),
                query_present=query_present,
            )
    finally:
        database.close()
    return records


def open_jsonl(path: Path):
    if path.suffix == ".gz":
        return gzip.open(path, mode="rt", encoding="utf-8")
    return path.open(mode="r", encoding="utf-8")


def load_kaikki(
    jsonl_path: Path, cases: Sequence[ReviewCase]
) -> Tuple[Dict[str, SourceRecord], Dict[str, object]]:
    target_words = {
        normalized_text(value)
        for case in cases
        for value in (case.query, case.expected_headword)
    }
    entries: Dict[str, List[str]] = {}
    headwords: Dict[str, str] = {}
    english_entries = 0
    english_headwords: Set[str] = set()
    english_senses = 0
    filtered_jsonl_bytes = 0
    size_estimate = sqlite3.connect(":memory:")
    size_estimate.executescript(
        """
        PRAGMA page_size = 4096;
        CREATE TABLE entries (
            id INTEGER PRIMARY KEY,
            headword TEXT NOT NULL,
            normalized_headword TEXT NOT NULL,
            part_of_speech TEXT NOT NULL
        );
        CREATE TABLE senses (
            entry_id INTEGER NOT NULL,
            position INTEGER NOT NULL,
            chinese_gloss TEXT NOT NULL,
            PRIMARY KEY (entry_id, position)
        ) WITHOUT ROWID;
        """
    )
    with open_jsonl(jsonl_path) as source:
        for line_number, line in enumerate(source, start=1):
            try:
                item = json.loads(line)
            except json.JSONDecodeError as error:
                raise ValueError(
                    f"{jsonl_path}:{line_number}: invalid JSON"
                ) from error
            if item.get("lang_code") != "en":
                continue
            headword = str(item.get("word", ""))
            key = normalized_text(headword)
            english_entries += 1
            english_headwords.add(key)
            senses = item.get("senses", [])
            english_senses += len(senses)
            filtered_jsonl_bytes += len(line.encode("utf-8"))
            cursor = size_estimate.execute(
                """
                INSERT INTO entries(headword, normalized_headword, part_of_speech)
                VALUES (?, ?, ?)
                """,
                (headword, key, str(item.get("pos", "unknown"))),
            )
            entry_id = cursor.lastrowid
            size_estimate.executemany(
                """
                INSERT INTO senses(entry_id, position, chinese_gloss)
                VALUES (?, ?, ?)
                """,
                (
                    (entry_id, position, gloss)
                    for position, gloss in enumerate(
                        unique_preserving_order(
                            gloss
                            for sense in senses
                            for gloss in sense.get("glosses", [])
                            if isinstance(gloss, str)
                            and contains_han_text(gloss)
                        )
                    )
                ),
            )
            if key not in target_words:
                continue
            glosses = entries.setdefault(key, [])
            headwords.setdefault(key, headword)
            for sense in item.get("senses", []):
                glosses.extend(
                    gloss
                    for gloss in sense.get("glosses", [])
                    if isinstance(gloss, str)
                )

    size_estimate.executescript(
        """
        CREATE INDEX entries_headword_idx ON entries(normalized_headword);
        CREATE INDEX senses_entry_idx ON senses(entry_id);
        """
    )
    estimated_sqlite_bytes = (
        size_estimate.execute("PRAGMA page_count").fetchone()[0]
        * size_estimate.execute("PRAGMA page_size").fetchone()[0]
    )
    size_estimate.close()
    return records_from_headword_map(cases, entries, headwords), {
        "english_entries": english_entries,
        "english_headwords": len(english_headwords),
        "english_senses": english_senses,
        "filtered_uncompressed_jsonl_bytes": filtered_jsonl_bytes,
        "estimated_minimal_sqlite_bytes": estimated_sqlite_bytes,
        "sqlite_estimate_excludes": "pronunciations, forms, attribution metadata",
    }


def split_ecdict_translation(value: str) -> List[str]:
    return unique_preserving_order(
        line for line in value.replace("\\n", "\n").splitlines()
    )


def load_ecdict(
    csv_path: Path, cases: Sequence[ReviewCase]
) -> Dict[str, SourceRecord]:
    target_words = {
        normalized_text(value)
        for case in cases
        for value in (case.query, case.expected_headword)
    }
    entries: Dict[str, List[str]] = {}
    headwords: Dict[str, str] = {}
    csv.field_size_limit(min(sys.maxsize, 2_147_483_647))
    with csv_path.open(mode="r", encoding="utf-8-sig", newline="") as source:
        for row in csv.DictReader(source):
            headword = row.get("word", "")
            key = normalized_text(headword)
            if key not in target_words:
                continue
            headwords.setdefault(key, headword)
            entries.setdefault(key, []).extend(
                split_ecdict_translation(row.get("translation", ""))
            )

    return records_from_headword_map(cases, entries, headwords)


def records_from_headword_map(
    cases: Sequence[ReviewCase],
    entries: Mapping[str, Sequence[str]],
    headwords: Mapping[str, str],
) -> Dict[str, SourceRecord]:
    records: Dict[str, SourceRecord] = {}
    for case in cases:
        query = normalized_text(case.query)
        expected = normalized_text(case.expected_headword)
        definition_key = expected if expected in entries else query
        if definition_key not in entries:
            continue
        records[query] = SourceRecord(
            headword=headwords[definition_key],
            glosses=unique_preserving_order(entries[definition_key]),
            query_present=query in entries,
        )
    return records


def gloss_matches(gloss: str, terms: Sequence[str]) -> bool:
    normalized_gloss = normalized_text(gloss)
    return any(
        normalized_text(term) in normalized_gloss
        for term in terms
        if normalized_text(term)
    )


def contains_han_text(value: str) -> bool:
    return any(
        "\u3400" <= character <= "\u4dbf"
        or "\u4e00" <= character <= "\u9fff"
        or "\uf900" <= character <= "\ufaff"
        for character in value
    )


def evaluate_source(
    cases: Sequence[ReviewCase], records: Mapping[str, SourceRecord]
) -> Dict[str, object]:
    case_results = []
    for case in cases:
        record = records.get(normalized_text(case.query))
        glosses = list(record.glosses) if record else []
        case_results.append(
            {
                "query": case.query,
                "category": case.category,
                "covered": record is not None,
                "query_present": record.query_present if record else False,
                "usable_chinese_gloss": any(
                    contains_han_text(gloss) for gloss in glosses
                ),
                "sense_count": len(glosses),
                "first_gloss_matches": bool(glosses)
                and gloss_matches(
                    glosses[0], case.acceptable_first_gloss_terms
                ),
                "any_gloss_matches": any(
                    gloss_matches(gloss, case.acceptable_first_gloss_terms)
                    for gloss in glosses
                ),
            }
        )
    return {
        "summary": summarize(case_results),
        "categories": {
            category: summarize(
                item for item in case_results if item["category"] == category
            )
            for category in sorted({case.category for case in cases})
        },
        "cases": case_results,
    }


def summarize(results: Iterable[Mapping[str, object]]) -> Dict[str, object]:
    items = list(results)
    total = len(items)

    def count(field: str) -> int:
        return sum(bool(item[field]) for item in items)

    def ratio(value: int) -> float:
        return round(value / total, 4) if total else 0.0

    covered = count("covered")
    query_present = count("query_present")
    usable = count("usable_chinese_gloss")
    first_matches = count("first_gloss_matches")
    any_matches = count("any_gloss_matches")
    return {
        "cases": total,
        "covered": covered,
        "coverage_ratio": ratio(covered),
        "query_present": query_present,
        "query_present_ratio": ratio(query_present),
        "usable_chinese_gloss": usable,
        "usable_chinese_gloss_ratio": ratio(usable),
        "first_gloss_matches": first_matches,
        "first_gloss_match_ratio": ratio(first_matches),
        "any_gloss_matches": any_matches,
        "any_gloss_match_ratio": ratio(any_matches),
        "average_sense_count": round(
            sum(int(item["sense_count"]) for item in items) / total, 2
        )
        if total
        else 0.0,
    }


def evaluate_quality_gate(
    summary: Mapping[str, object], thresholds: Mapping[str, float]
) -> Dict[str, object]:
    failures = [
        {
            "metric": metric,
            "actual": summary[metric],
            "minimum": minimum,
        }
        for metric, minimum in sorted(thresholds.items())
        if float(summary[metric]) < float(minimum)
    ]
    return {"passed": not failures, "failures": failures}


def verified_source(
    path: Path, manifest_entry: Mapping[str, object]
) -> Dict[str, object]:
    actual_hash = sha256(path)
    expected_hash = str(manifest_entry["sha256"])
    if actual_hash != expected_hash:
        raise ValueError(
            f"{path}: SHA-256 mismatch; expected {expected_hash}, "
            f"got {actual_hash}"
        )
    return {
        "byte_count": path.stat().st_size,
        "sha256": actual_hash,
        "revision": manifest_entry["revision"],
        "license": manifest_entry["license"],
        "redistribution_status": manifest_entry["redistribution_status"],
    }


def build_report(
    review_path: Path,
    manifest_path: Path,
    freedict_path: Path,
    kaikki_path: Path,
    ecdict_path: Optional[Path],
) -> Dict[str, object]:
    review_document = json.loads(review_path.read_text(encoding="utf-8"))
    cases = load_review_cases(review_path)
    thresholds = review_document["decision_thresholds"]
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    sources = manifest["sources"]
    kaikki_records, kaikki_statistics = load_kaikki(kaikki_path, cases)
    report_sources = {
        "freedict_source_order": {
            "metadata": verified_source(freedict_path, sources["freedict"]),
            **evaluate_source(cases, load_freedict(freedict_path, cases)),
        },
        "freedict_task23_projection": {
            "metadata": {
                **verified_source(freedict_path, sources["freedict"]),
                "adaptation": "stable common-parts-before-proper-noun ordering",
            },
            **evaluate_source(
                cases,
                load_freedict(
                    freedict_path,
                    cases,
                    prioritize_common_senses=True,
                ),
            ),
        },
        "kaikki_zhwiktionary": {
            "metadata": verified_source(
                kaikki_path, sources["kaikki_zhwiktionary"]
            ),
            "corpus_statistics": kaikki_statistics,
            **evaluate_source(cases, kaikki_records),
        },
    }
    if ecdict_path is not None:
        report_sources["ecdict_internal_reference"] = {
            "metadata": verified_source(ecdict_path, sources["ecdict"]),
            **evaluate_source(cases, load_ecdict(ecdict_path, cases)),
        }
    for source in report_sources.values():
        source["quality_gate"] = evaluate_quality_gate(
            source["summary"], thresholds
        )
    return {
        "schema_version": 1,
        "evaluation_date": manifest["evaluation_date"],
        "review_set": {
            "path": str(review_path),
            "sha256": sha256(review_path),
            "case_count": len(cases),
            "decision_thresholds": thresholds,
        },
        "sources": report_sources,
    }


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--review-set", type=Path, required=True)
    parser.add_argument("--source-manifest", type=Path, required=True)
    parser.add_argument("--freedict-db", type=Path, required=True)
    parser.add_argument("--kaikki-jsonl", type=Path, required=True)
    parser.add_argument("--ecdict-csv", type=Path)
    parser.add_argument("--output", type=Path)
    arguments = parser.parse_args()

    report = build_report(
        review_path=arguments.review_set,
        manifest_path=arguments.source_manifest,
        freedict_path=arguments.freedict_db,
        kaikki_path=arguments.kaikki_jsonl,
        ecdict_path=arguments.ecdict_csv,
    )
    serialized = json.dumps(
        report, ensure_ascii=False, indent=2, sort_keys=True
    )
    if arguments.output:
        arguments.output.parent.mkdir(parents=True, exist_ok=True)
        arguments.output.write_text(serialized + "\n", encoding="utf-8")
    else:
        print(serialized)


if __name__ == "__main__":
    main()
