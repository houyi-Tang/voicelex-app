# Dictionary Data Audit

## Selected source

- Dataset: FreeDict English-Chinese (`eng-zho`)
- Edition: `2025.11.23`
- Publisher/maintainer: FreeDict / Karl Bartel
- Upstream chain declared in the TEI header: Wiktionary, processed through
  DBnary and WikDict, distributed by FreeDict
- Source archive:
  `freedict-eng-zho-2025.11.23.src.tar.xz`
- Archive SHA-512:
  `25aed0f1d7de68919aa9da1ba92d67f566ae4ea81660f42071c81fc21e56d4b210d61df379315678648c45ca7e52c4a0ba2eec009fbaab7c72e7472489e1fc4c`
- TEI SHA-256:
  `76e15cbc8497b479ebd3834259d52366f051e16eca44c3b50fced7a78f191fb3`
- Declared source size: 26,660 source entries
- License: Creative Commons Attribution-ShareAlike 3.0 Unported

The TEI header names the dataset, edition, maintainer, publisher, source
chain, and license. The official archive checksum was verified before import.
VoiceLex includes the license text, source URL, importer, and derived SQLite
database. The derived database remains under CC BY-SA 3.0; the license does
not apply to VoiceLex code or other independent parts of the app.

## Import decisions

- Duplicate part-of-speech entries are merged by normalized headword while
  preserving their source order.
- Top-level translated senses become ordered `DictionarySense` rows. When a
  merged headword contains both common and proper-noun senses, the importer
  stably places the common senses first. Relative source order within each
  group is preserved, and no sense is removed by this ordering pass.
- Twenty source senses with an empty Chinese translation are excluded.
- Regular forms are generated conservatively by part of speech, and a small
  factual irregular-form table covers common verbs and nouns.
- Exact headwords always win over a generated form with the same spelling.
- FreeDict has no frequency field. Production ranks therefore remain null;
  the importer supports an optional audited rank TSV for a future source.

The selected release imports 24,772 unique usable headwords, far beyond the
112-word test stub. The derived database contains 30,341 ordered senses,
41,077 deduplicated pronunciations, and 20,417 form mappings in a 7.3 MB
bundle with SHA-256
`5edbe48f67024bffe0027e613a9e9d73c742cbb909ff5b8095f785724f6f1f5e`.

## Simulator measurements

Measured on the iPhone 17 / iOS 26.5 simulator in a Debug test build on
2026-07-20:

- Database validation, 200 complete entry lookups, and 25 indexed prefix
  searches completed in about 0.1 seconds as one test case. Each operation
  also has a conservative 1–2 second regression ceiling.
- Five read-only connection and indexed-query iterations reported a peak
  test-process physical footprint of approximately 37.9 MB and 0 KB
  incremental physical memory per measured iteration.

These are simulator guardrails, not device claims. The same startup, lookup,
and memory checks remain part of the on-device sign-off checklist.

## Rejected source: ECDICT

ECDICT's repository has an MIT license and useful English-Chinese coverage,
but its README describes definitions, pronunciations, and vocabulary gathered
over time from an initially unidentified `EDictAZ.txt`, exam word lists,
scraping from assorted materials, open dictionaries, corpora, and community
contributions. The repository-level MIT file does not establish a complete
license chain for every assembled definition. VoiceLex therefore does not
redistribute ECDICT data in this task.

## Chinese descriptive-definition gap

FreeDict's Chinese translation citations are often short equivalents rather
than translations of the nested English definition. A proper noun may have a
complete encyclopedic description in `english_gloss` while `chinese_gloss`
contains only the Chinese headword. The importer preserves both source fields
faithfully; hiding English cannot manufacture a missing Chinese description.
The bundled database demonstrates this directly for `Iran`: its English gloss
describes the country, official name, and capital, while its Chinese gloss is
only `伊朗`.

Three approaches were evaluated for filling this gap:

- A separately licensed Chinese definition source is the best offline option,
  but it requires the same provenance and redistribution audit as FreeDict. No
  approved source is currently available.
- Import-time machine translation would require a reproducible model/provider
  snapshot, translation quality review, cost accounting, and a documented
  redistribution decision for the generated database.
- On-demand AI translation could upload only one selected English gloss, but it
  must be explicit and optional, use the existing BYOK privacy controls, retain
  the local-only fallback, and define whether generated text is cached.

Task 22 therefore adds a display preference only: users may hide English
glosses and use the reclaimed space for more existing Chinese senses. It does
not silently generate, upload, or persist translations. Translation should be
tracked separately once a source strategy and consent model are approved.

## Distribution obligations and caveat

Any distribution of the derived database must retain attribution, a license
link or copy, change disclosure, and ShareAlike terms for the database. The
derived database, license text, change list and deterministic importer are
published at <https://houyi-tang.github.io/voicelex-site/dictionary/> (public
repository `houyi-Tang/voicelex-site`; the VoiceLex app repository stays private).
Before App Store distribution, a human legal review should confirm that
Apple's then-current packaging and DRM terms do not add an effective
technological restriction prohibited by CC BY-SA 3.0. Personal development
device distribution is the current product target.

This audit is engineering documentation, not legal advice.
