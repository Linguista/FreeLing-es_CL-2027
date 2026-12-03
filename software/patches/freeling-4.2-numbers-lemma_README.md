# freeling-4.2-numbers-lemma_README.md

Documents `freeling-4.2-numbers-lemma.patch`, a change to FreeLing 4.2 made for FreeLing es-CL 2027 (decided 261203): a new option chooses the lemma of a number written in words, its numeric value (FreeLing's own behavior, the default) or the word itself. License: GNU Affero General Public License, version 3 or later, as FreeLing itself.

| File | What it is |
|---|---|
| `freeling-4.2-numbers-lemma.patch` | the change, as a unified diff against FreeLing 4.2 (`FreeLing-src-4.2.tar.gz` of `https://github.com/TALP-UPC/FreeLing/releases/tag/4.2`) |
| `freeling-4.2-numbers-lemma_README.md` | this file |

| File | FreeLing 4.2 (sha256) | With the change (sha256) |
|---|---|---|
| `src/include/freeling/morfo/analyzer_config.h` | `6d91cf0bafbd6a2e6ba8e18a0aec13467134c5e97cf6016d7faa2483e9bc6c82` | `89f7161e5f4e6e77fe4c6e0a275f2f2949b42957555c096c1562c0e9deafe765` |
| `src/include/freeling/morfo/maco.h` | `b2e9c3a25bb62351491195408c8f969813494e94a1ee827d83952699fdb05c5a` | `4a0875d828ae476f13476ef67197d6edab8d47c66730c2511afd62658228b705` |
| `src/include/freeling/morfo/maco_options.h` | `e3e0d3ef1d515f16edf0dbaa7539fcefc7ec12d58acdb58c68ed244827e99f14` | `ed2a3d0e6ec3f3d46e821aee1452d6e7368928e693373bf1e65601e97e5fd2de` |
| `src/libfreeling/analyzer.cc` | `d2b31c1813b6dac9be6a5c2a3c7f8c45cb8f6c2dff54f0b99222672fd845c355` | `a20c2d00fa0b40a764580626e257f6cfdbc4d6950c01a4370b5aa485ffaa5c7f` |
| `src/libfreeling/analyzer_config.cc` | `82228d8686c0eb1bef0e2320fddf07720da08c2ccb1f9513b9b65900c86b2240` | `d5d6fc38473525714bd7970bfada90071a7700587de590aaf7b5af12b250c127` |
| `src/libfreeling/maco.cc` | `7cd022fbdb9a91635f37d27b01d417b28ce1889d8c5242b1a6348527232568a1` | `ea1262f4af1d00a3161fc3892d4d1b9a3524689c386f1da28eee46bd6722b490` |
| `src/libfreeling/maco_options.cc` | `d2ebb116a5fed3ba437c58539a270914e9fddf42f13e0cef1cb31d2d4c631e95` | `e5a8e28dc90213883c295751aed07b4d76d184679a71838c69ba504c2f14651e` |

The patch itself: `f3870ed85e5ff079f70a6847f1a2c629f80c088a7dd066faff3cd0ccdfc8a4f9`.

## Contents

1. Purpose
2. What it changes
3. How it works in the code
4. Applying, building and installing
5. Verifying
6. Changelog

## 1. Purpose

FreeLing's numbers module gives a number written in words its numeric value as lemma: diez is 10, veintitrés is 23, mil quinientos is 1500. That is right for information extraction, and it is what the FreeLing es-CL 2027 configs keep by default. But in corpus work it is sometimes the word that is wanted: a search for the lemma diez should find diez. FreeLing 4.2 has no way to ask for that: its only switch, `--nonumb` (`NumbersDetection=no`), turns the numbers module off, and the tagger then reads diez as a feminine noun (NCFS000).

## 2. What it changes

A new option chooses the lemma:

| In a config | On the command line | Lemma of diez | Tag |
|---|---|---|---|
| `NumbersLemma=value` (the default) | `--numlemma value` | 10 | Z |
| `NumbersLemma=form` | `--numlemma form` | diez | Z |

With `form`, every word the numbers module reads, and that no later module has made part of something else, gets its own form, lowercased, as lemma: diez, veintitrés, mil_quinientos. Its tag is unchanged. Any other value stops the analyzer with the message "NumbersLemma must be value or form". With `value`, or without the option, FreeLing behaves exactly as before.

The dates and quantities modules read the numeric value (dates_es.cc turns the lemma of diez into 10 to build a date), so they work as before: the lemma is replaced only after they have run. A number they made part of a date or a quantity keeps the date's or the quantity's code.

## 3. How it works in the code

- `analyzer_config.h`, `analyzer_config.cc`: the config key `NumbersLemma` and the command-line option `--numlemma`, into `MACO_NumbersLemma` (default `value`).
- `maco_options.h`, `maco_options.cc`: the morphological analyzer's options carry it (`NumbersLemma`, `set_numbers_lemma`); `analyzer.cc` passes it on.
- `maco.h`, `maco.cc`: the analyzer refuses any value but `value` and `form`. In `maco::analyze`, with `form`, the words that have no analysis before the numbers module and have one after it are noted, with their lowercased form and the numeric lemma it gave them; after the quantities module, and before the probabilities module, every analysis of such a word whose lemma is still that numeric lemma gets the word's lowercased form instead.

## 4. Applying, building and installing

`packaging/patch-freeling.sh` applies it (change 14), after the five changes before it and checking the seven files by sha256 before and after. By hand, on an unpacked FreeLing 4.2:

```bash
patch -p1 < freeling-4.2-numbers-lemma.patch
```

then build and install FreeLing as usual.

## 5. Verifying

```bash
echo "el diez de diciembre llegaron veintitrés personas" | analyze -f es-cl.cfg --outlv tagged --output freeling --nonec --sense none
echo "el diez de diciembre llegaron veintitrés personas" | analyze -f es-cl.cfg --numlemma form --outlv tagged --output freeling --nonec --sense none
```

The first gives `diez 10 Z` and `veintitrés 23 Z` (the default); the second `diez diez Z` and `veintitrés veintitrés Z`. `packaging/test-freeling.sh` checks both, and that `--numlemma words` is refused.

## 6. Changelog

- 261203: first version.
