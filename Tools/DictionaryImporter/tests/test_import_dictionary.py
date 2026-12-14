import hashlib
import importlib.util
import sqlite3
import sys
import tempfile
import unittest
from pathlib import Path


IMPORTER_PATH = Path(__file__).parents[1] / "import_dictionary.py"
SPEC = importlib.util.spec_from_file_location("import_dictionary", IMPORTER_PATH)
IMPORTER = importlib.util.module_from_spec(SPEC)
assert SPEC.loader is not None
sys.modules[SPEC.name] = IMPORTER
SPEC.loader.exec_module(IMPORTER)


class DictionaryImporterTests(unittest.TestCase):
    def setUp(self):
        self.fixture = Path(__file__).parent / "fixtures" / "sample.tei"
        self.entries, self.parse_statistics = IMPORTER.parse_tei(self.fixture)
        self.manifest = {
            "archive_sha512": "fixture",
            "download_url": "https://example.invalid/sample.tei",
            "edition": "test",
            "license_name": "CC BY-SA 3.0",
            "license_url": "https://creativecommons.org/licenses/by-sa/3.0/",
            "name": "Importer fixture",
            "tei_sha256": IMPORTER.sha256(self.fixture),
        }

    def test_parser_merges_duplicate_headwords_and_preserves_common_sense_order(self):
        bright = next(entry for entry in self.entries if entry.headword == "bright")

        self.assertEqual(len(self.entries), 5)
        self.assertEqual(
            [sense.chinese_gloss for sense in bright.senses],
            ["明亮的", "亮色"],
        )
        self.assertEqual(
            self.parse_statistics["skipped_empty_translation_senses"], 1
        )

    def test_parser_stably_deprioritizes_proper_noun_senses(self):
        entry = next(entry for entry in self.entries if entry.headword == "Set")

        self.assertEqual(
            [
                (sense.part_of_speech, sense.chinese_gloss)
                for sense in entry.senses
            ],
            [
                ("adjective", "准备好的"),
                ("noun", "一套"),
                ("proper noun", "赛特"),
            ],
        )

    def test_database_resolves_regular_and_irregular_forms(self):
        with tempfile.TemporaryDirectory() as directory:
            database_path = Path(directory) / "dictionary.sqlite3"
            IMPORTER.build_database(
                self.entries,
                database_path,
                self.manifest,
                self.parse_statistics,
            )
            database = sqlite3.connect(database_path)

            rows = database.execute(
                """
                SELECT f.normalized_form, e.normalized_headword
                FROM forms f JOIN entries e ON e.id = f.entry_id
                WHERE f.normalized_form IN ('children', 'gave', 'running')
                ORDER BY f.normalized_form
                """
            ).fetchall()

            self.assertEqual(
                rows,
                [("children", "child"), ("gave", "give"), ("running", "run")],
            )

    def test_frequency_rank_file_is_optional_and_mapped(self):
        with tempfile.TemporaryDirectory() as directory:
            directory_path = Path(directory)
            ranks_path = directory_path / "ranks.tsv"
            ranks_path.write_text("1\tbright\n25\trun\n", encoding="utf-8")
            database_path = directory_path / "dictionary.sqlite3"

            IMPORTER.build_database(
                self.entries,
                database_path,
                self.manifest,
                self.parse_statistics,
                IMPORTER.load_frequency_ranks(ranks_path),
            )
            database = sqlite3.connect(database_path)

            self.assertEqual(
                database.execute(
                    """
                    SELECT normalized_headword, frequency_rank
                    FROM entries WHERE frequency_rank IS NOT NULL
                    ORDER BY frequency_rank
                    """
                ).fetchall(),
                [("bright", 1), ("run", 25)],
            )

    def test_same_input_produces_identical_database_bytes(self):
        with tempfile.TemporaryDirectory() as directory:
            first = Path(directory) / "first.sqlite3"
            second = Path(directory) / "second.sqlite3"
            for output in (first, second):
                IMPORTER.build_database(
                    self.entries,
                    output,
                    self.manifest,
                    self.parse_statistics,
                )

            self.assertEqual(
                hashlib.sha256(first.read_bytes()).hexdigest(),
                hashlib.sha256(second.read_bytes()).hexdigest(),
            )


if __name__ == "__main__":
    unittest.main()
