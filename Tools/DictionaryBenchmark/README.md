# VoiceLex Dictionary Source Benchmark

This standard-library-only tool compares offline English-Chinese dictionary
sources against a pinned, source-independent review set. It records aggregate
facts and per-word booleans, not candidate-source definition text. FreeDict is
reported both in original source order and with Task 23's stable proper-noun
demotion so the replacement decision measures the best reviewed local baseline.

The Kaikki candidate is the Chinese Wiktionary extraction filtered to English
entries (`lang_code == "en"`), because the English Wiktionary extraction has
English definitions rather than Chinese-first glosses. ECDICT is accepted only
as an internal quality reference and must not be committed or bundled.

## Inputs

Download the exact sources listed in `source_manifest.json`. The script rejects
files whose SHA-256 differs from the manifest.

```sh
python3 Tools/DictionaryBenchmark/benchmark_dictionary_sources.py \
  --review-set Tools/DictionaryBenchmark/review_words.json \
  --source-manifest Tools/DictionaryBenchmark/source_manifest.json \
  --freedict-db VoiceLex/Resources/VoiceLexDictionary.sqlite3 \
  --kaikki-jsonl /path/to/zh-extract.jsonl.gz \
  --ecdict-csv /path/to/ecdict.csv \
  --output build/dictionary-source-results.json
```

`first_gloss_matches` is a conservative review proxy: the first Chinese gloss
must contain one of the case's hand-authored acceptable terms.
`any_gloss_matches` distinguishes bad ordering from complete semantic absence.
Inflected review cases evaluate the expected lemma definition while separately
recording whether the literal query exists in the candidate export.
The quality gate and its minimum ratios are stored beside the cases in
`review_words.json`; redistribution approval remains a separate mandatory gate.

## Tests

```sh
python3 -m unittest discover \
  -s Tools/DictionaryBenchmark/tests \
  -p 'test_*.py'
```
