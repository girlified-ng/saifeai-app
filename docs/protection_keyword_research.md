# Protection Keyword Research (2026-07)

Sources used to expand `ProtectionKeywordStore.defaultKeywords`:

| Source | URL | Categories extracted |
|--------|-----|---------------------|
| AFP grooming glossary | https://www.afp.gov.au/news-centre/media-release/afp-releases-glossary-terms-used-some-sex-predators-groom-children | Grooming acronyms, sexual solicitation |
| Beau Biden Foundation | https://www.beaubidenfoundation.org/wp-content/uploads/2025/04/Acronyms-1.pdf | Parent-alert codes, grooming |
| High Speed Training guide | https://www.highspeedtraining.co.uk/hub/wp-content/uploads/2025/04/text-abbreviations-and-acronyms-guide.pdf | Bullying, grooming, self-harm |
| eSafety Commissioner | https://www.esafety.gov.au/parents/issues-and-advice/grooming-or-unwanted-contact | Category validation (no term list) |
| HiddenSignals_v1 (reference) | https://huggingface.co/datasets/dovzhikova/HiddenSignals_v1 | Crisis slang evasions |

## Added terms (~45 net new)

### Harassment / bullying
`stfu`, `gtfo`, `idgaf`, `182`, `i hate you`, `ratioed`, `you're trash`, `kill urself`

### Grooming / sexual solicitation
`catch a case`, `kpc`, `keep parents clueless`, `fyeo`, `paw`, `parents are watching`, `rule 34`, `sneaky link`, `smash`, `dm;hs`, `mirl`, `swak`, `lmp`, `asl`, `adr`, `dum`, `gypo`, `ipn`, `s2r`, `53x`, `noods`, `nood`, `send pics`, `trade pics`, `get naked`, `code 9`

### Self-harm evasions
`minecraft myself`, `toaster bath`

### Coercion / abuse
`gaslighting`, `love bomb`, `revenge porn`, `sextortion`, `deepfake nudes`

### Sexual / platform slang
`down bad`, `thirst trap`, `link in bio`, `premium snap`, `sugar baby`, `findom`

## Rejected (false-positive or out of scope)

| Term | Reason |
|------|--------|
| `pos` | Matches "positive", "compose" (removed previously) |
| `9`, `8` | Too short; high false-positive rate |
| `of` | Kept existing entry; matches "of" as word — documented FP risk |
| `ana` | Kept existing; matches inside "banana" — word boundary mitigates |
| `body count` | Benign gaming/statistics usage |
| `check out` | Common benign phrase |
| `snacc`, `snack` | Often non-sexual compliment |
| `pov` | Overwhelmingly benign video format |
| `smh`, `lol` | Benign abbreviations |
| Racial slurs / identity hate | Out of scope for keyword-only matching |
| Emoji-only signals | Not detectable by text matcher |

## Existing high-FP terms (kept, not removed)

`of`, `sex`, `ana`, `corn`, `pal`, `mos` — retained for user-facing protection value; word-boundary matching reduces but does not eliminate false positives.

## Install behavior

`mergeDefaultKeywordsIfMissing()` unions new defaults into saved keywords on `ensureKeywordsConfigured()` without removing user edits.
