import csv
import gzip
import importlib.util
import json
import sqlite3
import sys
import tempfile
import unittest
from pathlib import Path


BENCHMARK_PATH = (
    Path(__file__).parents[1] / "benchmark_dictionary_sources.py"
)
SPEC = importlib.util.spec_from_file_location(
    "benchmark_dictionary_sources", BENCHMARK_PATH
)
BENCHMARK = importlib.util.module_from_spec(SPEC)
assert SPEC.loader is not None
sys.modules[SPEC.name] = BENCHMARK
SPEC.loader.exec_module(BENCHMARK)


class DictionarySourceBenchmarkTests(unittest.TestCase):
    def setUp(self):
        self.temporary_directory = tempfile.TemporaryDirectory()
        self.directory = Path(self.temporary_directory.name)
        self.review_path = self.directory / "review.json"
        self.freedict_path = self.directory / "freedict.sqlite3"
        self.kaikki_path = self.directory / "kaikki.jsonl.gz"
        self.ecdict_path = self.directory / "ecdict.csv"
        self.manifest_path = self.directory / "manifest.json"

        self.review_path.write_text(
            json.dumps(
                {
                    "decision_thresholds": {
                        "any_gloss_match_ratio": 0.6,
                        "coverage_ratio": 0.6,
                        "first_gloss_match_ratio": 0.6,
                        "usable_chinese_gloss_ratio": 0.6,
                    },
                    "cases": [
                        {
                            "query": "set",
                            "category": "polysemy",
                            "acceptable_first_gloss_terms": [
                                "设置",
                                "設置",
                            ],
                        },
                        {
                            "query": "children",
                            "expected_headword": "child",
                            "category": "inflection",
                            "acceptable_first_gloss_terms": [
                                "儿童",
                                "兒童",
                            ],
                        },
                        {
                            "query": "missing",
                            "category": "coverage",
                            "acceptable_first_gloss_terms": ["缺少"],
                        },
                    ]
                },
                ensure_ascii=False,
            ),
            encoding="utf-8",
        )
        self.create_freedict_fixture()
        self.create_kaikki_fixture()
        self.create_ecdict_fixture()
        self.create_manifest()

    def tearDown(self):
        self.temporary_directory.cleanup()

    def create_freedict_fixture(self):
        database = sqlite3.connect(self.freedict_path)
        database.executescript(
            """
            CREATE TABLE entries (
                id INTEGER PRIMARY KEY,
                headword TEXT NOT NULL,
                normalized_headword TEXT NOT NULL UNIQUE
            );
            CREATE TABLE senses (
                entry_id INTEGER NOT NULL,
                position INTEGER NOT NULL,
                part_of_speech TEXT NOT NULL,
                chinese_gloss TEXT NOT NULL
            );
            CREATE TABLE forms (
                normalized_form TEXT PRIMARY KEY,
                entry_id INTEGER NOT NULL
            );
            INSERT INTO entries VALUES (1, 'set', 'set');
            INSERT INTO entries VALUES (2, 'child', 'child');
            INSERT INTO senses VALUES (1, 0, 'proper noun', '赛特');
            INSERT INTO senses VALUES (1, 1, 'verb', '设置');
            INSERT INTO senses VALUES (2, 0, 'noun', '儿童');
            INSERT INTO forms VALUES ('children', 2);
            """
        )
        database.commit()
        database.close()

    def create_kaikki_fixture(self):
        items = [
            {
                "word": "set",
                "lang_code": "en",
                "senses": [{"glosses": ["設置", "集合"]}],
            },
            {
                "word": "child",
                "lang_code": "en",
                "senses": [{"glosses": ["兒童"]}],
            },
            {
                "word": "set",
                "lang_code": "de",
                "senses": [{"glosses": ["Satz"]}],
            },
        ]
        with gzip.open(self.kaikki_path, "wt", encoding="utf-8") as output:
            for item in items:
                output.write(json.dumps(item, ensure_ascii=False) + "\n")

    def create_ecdict_fixture(self):
        with self.ecdict_path.open(
            "w", encoding="utf-8", newline=""
        ) as output:
            writer = csv.DictWriter(
                output, fieldnames=["word", "translation"]
            )
            writer.writeheader()
            writer.writerow(
                {"word": "set", "translation": "v. 设置\\nn. 集合"}
            )
            writer.writerow({"word": "child", "translation": "n. 儿童"})

    def create_manifest(self):
        def source(path, status):
            return {
                "sha256": BENCHMARK.sha256(path),
                "revision": "fixture",
                "license": "fixture",
                "redistribution_status": status,
            }

        self.manifest_path.write_text(
            json.dumps(
                {
                    "evaluation_date": "2026-07-23",
                    "sources": {
                        "freedict": source(
                            self.freedict_path, "approved-and-bundled"
                        ),
                        "kaikki_zhwiktionary": source(
                            self.kaikki_path, "candidate"
                        ),
                        "ecdict": source(
                            self.ecdict_path, "internal-reference-only"
                        ),
                    },
                }
            ),
            encoding="utf-8",
        )

    def test_report_distinguishes_ordering_coverage_and_query_support(self):
        report = BENCHMARK.build_report(
            review_path=self.review_path,
            manifest_path=self.manifest_path,
            freedict_path=self.freedict_path,
            kaikki_path=self.kaikki_path,
            ecdict_path=self.ecdict_path,
        )

        freedict = report["sources"]["freedict_source_order"]
        projected = report["sources"]["freedict_task23_projection"]
        kaikki = report["sources"]["kaikki_zhwiktionary"]
        ecdict = report["sources"]["ecdict_internal_reference"]

        self.assertEqual(freedict["summary"]["covered"], 2)
        self.assertEqual(freedict["summary"]["first_gloss_matches"], 1)
        self.assertEqual(freedict["summary"]["any_gloss_matches"], 2)
        self.assertEqual(freedict["summary"]["query_present"], 2)
        self.assertEqual(projected["summary"]["first_gloss_matches"], 2)
        self.assertEqual(kaikki["summary"]["first_gloss_matches"], 2)
        self.assertEqual(kaikki["summary"]["query_present"], 1)
        self.assertEqual(ecdict["summary"]["first_gloss_matches"], 2)
        self.assertEqual(ecdict["summary"]["query_present"], 1)
        self.assertFalse(freedict["quality_gate"]["passed"])
        self.assertTrue(projected["quality_gate"]["passed"])

    def test_report_does_not_copy_candidate_gloss_text(self):
        report = BENCHMARK.build_report(
            review_path=self.review_path,
            manifest_path=self.manifest_path,
            freedict_path=self.freedict_path,
            kaikki_path=self.kaikki_path,
            ecdict_path=self.ecdict_path,
        )

        serialized = json.dumps(report, ensure_ascii=False)

        self.assertNotIn("赛特", serialized)
        self.assertNotIn("v. 设置", serialized)
        self.assertNotIn("n. 集合", serialized)

    def test_manifest_hash_mismatch_is_rejected(self):
        manifest = json.loads(self.manifest_path.read_text(encoding="utf-8"))
        manifest["sources"]["kaikki_zhwiktionary"]["sha256"] = "0" * 64
        self.manifest_path.write_text(
            json.dumps(manifest), encoding="utf-8"
        )

        with self.assertRaisesRegex(ValueError, "SHA-256 mismatch"):
            BENCHMARK.build_report(
                review_path=self.review_path,
                manifest_path=self.manifest_path,
                freedict_path=self.freedict_path,
                kaikki_path=self.kaikki_path,
                ecdict_path=None,
            )

    def test_chinese_gloss_detection_requires_han_text(self):
        self.assertTrue(BENCHMARK.contains_han_text("n. 儿童"))
        self.assertFalse(BENCHMARK.contains_han_text("n. child"))


if __name__ == "__main__":
    unittest.main()
