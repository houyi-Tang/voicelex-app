# Dictionary Source Replacement Evaluation

Evaluation date: 2026-07-23

## Decision

Retain the audited FreeDict `eng-zho` database for now and merge Task 23's
common-sense-first ordering independently. Do not replace it with the evaluated
Kaikki Chinese Wiktionary export: that candidate fails every pinned quality
threshold, especially ordinary fiction coverage. Do not bundle ECDICT despite
its much stronger benchmark result because the assembled definition data still
lacks a source-by-source redistribution chain.

No production dictionary was changed by Task 26. A migration task should be
created only after a candidate passes both the quality and redistribution
gates.

## Method

The source-independent review set contains 120 queries:

- 30 common polysemous words and proper-name collisions
- 30 ordinary fiction words
- 30 nonfiction words
- 15 inflected forms evaluated against their expected lemma
- 15 words seen in VoiceLex device testing or central to the product

Each case lists several acceptable Chinese terms before candidate output is
read. The benchmark records whether a source covers the word, provides Han-text
glosses, puts an acceptable meaning first, or contains one anywhere. It never
writes source gloss text into the result artifact.

The pinned quality gate requires at least 95% coverage, 90% usable Chinese
glosses, 80% acceptable first glosses, and 90% acceptable glosses anywhere.
These keyword checks are conservative review proxies, not claims of complete
lexicographic correctness.

## Results

| Source | Redistribution gate | Coverage | Usable Chinese | First gloss | Any gloss | Input / estimate |
|---|---:|---:|---:|---:|---:|---:|
| FreeDict source order | Pass | 96.7% | 96.7% | 60.0% | 74.2% | 7.3 MiB bundled SQLite |
| FreeDict with Task 23 ordering | Pass | 96.7% | 96.7% | 61.7% | 74.2% | 7.3 MiB bundled SQLite |
| Kaikki Chinese Wiktionary, English entries | Conditional | 60.0% | 51.7% | 32.5% | 41.7% | 215.1 MiB source archive; 10.3 MiB minimal SQLite estimate |
| ECDICT internal reference | Fail | 100% | 100% | 91.7% | 97.5% | 62.9 MiB CSV |

The Kaikki size estimate contains 86,768 English headwords and 125,361 senses
in a minimal indexed SQLite schema. It excludes pronunciations, forms, and
attribution metadata, so it is a lower-bound engineering estimate rather than a
shipping-size promise.

Task 23 improves only two additional first-gloss judgments across the whole
review set, both in the polysemy group. This confirms that proper-noun ordering
is worth fixing but cannot repair incorrect or missing Chinese meanings in the
underlying FreeDict data.

Kaikki's weakest category is fiction: only 40% coverage, 33.3% usable Chinese,
and 20% acceptable first glosses. Its Chinese Wiktionary export is therefore a
useful supplemental research source, not a viable VoiceLex replacement.

ECDICT is the only evaluated source that passes the numeric quality gate. Its
repository explains that the database accumulated material from an old
`EDictAZ.txt`, exam lists, crawled resources, corpora, open dictionaries, and
community contributions. A repository-level MIT file does not establish that
every imported definition can be redistributed under MIT. Aggregate benchmark
facts are retained, but no ECDICT definition text is committed.

## Source and license record

- FreeDict remains pinned and audited in
  [`DictionaryDataAudit.md`](DictionaryDataAudit.md).
- Kaikki snapshot:
  `zh-extract.jsonl.gz`, Last-Modified `2026-07-20 10:00:35 GMT`,
  SHA-256
  `120699dff161d7688ae05638b59e31dee7019bbcf1827954c4c57e228d620e21`.
  Kaikki states that its extracts inherit Wiktionary licenses. Chinese
  Wiktionary publishes text under CC BY-SA 4.0 and GFDL; attribution,
  ShareAlike, change disclosure, and any entry-specific exceptions still need
  to be handled in a shipping importer.
- ECDICT internal snapshot: commit
  `bc015ed2e24a7abef49fc6dbbb7fe32c1dadaf8b`, SHA-256
  `1a6947e04785db63613a92e14903cdae7954f7e84860b10e68e5c7cbb3f9c3cf`.
  Its data remains internal-reference-only.

Primary references:

- [Kaikki raw data downloads](https://kaikki.org/dictionary/rawdata.html)
- [Chinese Wiktionary copyright information](https://zh.wiktionary.org/zh-hans/Wiktionary:%E7%89%88%E6%9D%83%E4%BF%A1%E6%81%AF)
- [Wikimedia dump license information](https://dumps.wikimedia.org/legal.html)
- [ECDICT source and provenance description](https://github.com/skywind3000/ECDICT)

## Reproduction

The exact hashes, source status, and commands live in
`Tools/DictionaryBenchmark`. The committed result JSON contains only metrics,
counts, booleans, and source metadata. Candidate source archives are deliberately
excluded from the repository.

## Remaining path to a replacement

A future replacement must either establish a redistributable provenance chain
for a source with ECDICT-level quality, obtain a commercial offline license, or
identify another audited dataset that passes the same review set. Expanding the
review set with additional real-device misses is expected; weakening the gate
to make an available source pass is not.
