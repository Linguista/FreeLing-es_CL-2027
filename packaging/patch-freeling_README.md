# patch-freeling_README.md

Documents `patch-freeling.sh` 1.9.0.

## Purpose

Applies to an unpacked FreeLing 4.2 source tree every change FreeLing es-CL 2027 is built with: the source fixes current compilers need (C++17, `<cmath>` in five files, the two errors in unused templates), the install fix and Spanish only (the language list limited to `es`, the variants to FreeLing Old `es/es-old` and `es/es-cl`; the English and Portuguese data the source tarball carries, the Argentine variant `es/es-ar` and the configs of every other language deleted from the tree, so nothing of them is built or installed, decided 261112), the fix of the bug that aborts word-sense annotation, the name-class change (`software/patches/freeling-4.2-np-classes.patch`), and the six fixes FreeLing 4.2 needs to build and run on Windows with GCC (MSYS2's UCRT64, the Windows build): each takes effect only there (under `__MINGW32__`, or in a Windows-only part of a `CMakeLists.txt`), so Linux and macOS build exactly as before; and the known-roots change of the affix analysis (`software/patches/freeling-4.2-known-roots.patch`, change 10, decided 261116): a word read as a dictionary root and a suffix is not also taken apart into a prefix, another root and a suffix (reírse is no longer reir + se, acompañarlo no longer aacompañar + lo), and a root with the accent of a hiatus keeps it when the word is split (reír + me); the probability columns and the ambiguous multiwords (changes 11 and 12, below); FreeLing Old's parser (change 13, below); the lemma of a number, the analysis levels of a config, 64-bit ARM and portable packages (changes 14 to 17, below). The README's section "If you really want to try and build this rather than use a package..." explains each one.

## Usage

```bash
packaging/patch-freeling.sh FreeLing-4.2 software/patches/freeling-4.2-np-classes.patch software/patches/freeling-4.2-known-roots.patch software/patches/freeling-4.2-tag-probabilities.patch software/patches/freeling-4.2-ambiguous-multiwords.patch software/patches/freeling-4.2-numbers-lemma.patch
```

The first argument is the unpacked source folder of `FreeLing-src-4.2.tar.gz`; the second, the name-class patch; the third, the known-roots patch; the fourth, the tag-probabilities patch (the CoNLL columns `LEX_PROB` and `TAG_PROB`); the fifth, the ambiguous-multiwords patch (multiwords marked `A` decided by the tagger), which builds on the fourth and is applied after it; the sixth, the numbers-lemma patch (the option `NumbersLemma`). All six are required.

## Changes 11 and 12

| | Patch | The change |
|---|---|---|
| 11 | `freeling-4.2-tag-probabilities.patch` | two new CoNLL columns: `LEX_PROB`, the probability of the selected reading among the readings of the word, and `TAG_PROB`, the probability the tagger gives the selected tag in its sentence |
| 12 | `freeling-4.2-ambiguous-multiwords.patch` | a defect of FreeLing 4.2 fixed: it reads the `A` (ambiguous) flag of its multiword file and never uses it, so every multiword was always joined; the tagger now decides, and the flag may carry a weight (`A:0.9`) |

Each has a README in `software/patches/`. The twelve files they change (the tagger, the class `word`, the multiword module, the probabilities module and the CoNLL reader and writer) must be FreeLing 4.2's before, by sha256, and have the sha256 the two READMEs give after.

## Change 13

FreeLing 4.2's own config for FreeLing Old, `data/config/es-old.cfg`, names its parser's files where FreeLing 4.2 has none: `GrammarFile=$FREELINGSHARE/es/grammar-dep.dat` and `DepTxalaFile=$FREELINGSHARE/es/dep/dependences.dat`. FreeLing Old has no parser setting of its own, so it uses FreeLing's default, the rule-based txala parser, which needs both files; asked to parse (`--outlv dep`), it stopped with "GRAMMAR: Error opening file '.../es/grammar-dep.dat'". The two lines now name the files FreeLing 4.2 has, as its `es.cfg` names them: `es/chunker/grammar-chunk.dat` and `es/dep_txala/dependences.dat`. The config must be FreeLing 4.2's before (sha256 `dbb29e19b98fc56dcfbd6dc5267b0f4fc3bfa8f61e3212798bac0f840a1a2b7a`) and has the sha256 `4215d956fbd59aea416afce87b677c49a2d519e6bb6f558dbc39d35d3043dc3b` after; the two files must be in the tree. Nothing else in FreeLing Old changes: its dictionary, tagger and rules are FreeLing's, and it still reads no multiwords and no currencies (`MultiwordsDetection=no`, `QuantitiesDetection=no`, as FreeLing ships it). The parser's rules were written for modern Spanish.

## Changes 14 to 17

| | The change | Files |
|---|---|---|
| 14 | `software/patches/freeling-4.2-numbers-lemma.patch` (its README beside it): a new option, `NumbersLemma` in a config and `--numlemma` on the command line. `value`, the default, is FreeLing's own behavior: a number written in words has its numeric value as lemma (diez is 10). `form` gives it the word itself, lowercased (diez is diez). The dates and quantities modules still read the numeric value | `analyzer_config.h`, `analyzer_config.cc`, `analyzer.cc`, `maco.h`, `maco.cc`, `maco_options.h`, `maco_options.cc` |
| 15 | the analysis levels of a config are used. The command-line options `--inplv` and `--outlv` share their variables with the config keys `InputLevel` and `OutputLevel`, and gave a default of their own that was applied after the config's value, so a level set in a config file was never used (the reason the FreeLing es-CL 2027 configs had to be run with `--outlv dep`). The two options no longer carry a default: a level given on the command line still wins, the config's level is used when none is given, and the defaults stay `text` and `tagged` | `analyzer_config.cc` |
| 16 | 64-bit ARM. dynet allocated aligned memory with `_mm_malloc` from `mm_malloc.h`, which exists only on x86; elsewhere it now uses `posix_memalign` and `free`, and on Windows on ARM `_aligned_malloc` and `_aligned_free`. `analyzer::safe_getline` kept each character in a `wchar_t` and compared it with `EOF`; `wchar_t` is unsigned on 64-bit ARM, where GCC rejects that; the character is now kept in the stream buffer's `int_type`. x86 builds as before | `src/libdynet/dynet/mem.cc`, `src/libfreeling/analyzer.cc` |
| 17 | packages that run on other machines, and CMake 4. A CMake option `PORTABLE` (off by default, so a local build is unchanged) leaves out dynet's `-march=native`, which tunes the code for the processor that builds it; `build-freeling.sh` and the macOS and Windows jobs build with `-DPORTABLE=ON`. dynet asks for CMake 3.5, which CMake 4 accepts, instead of 2.8 | `CMakeLists.txt`, `src/libdynet/CMakeLists.txt` |

The seven files of change 14, and `mem.cc` and dynet's `CMakeLists.txt`, must be FreeLing 4.2's before (sha256 in the script) and the seven have the sha256 of the patch's README after it; changes 15 to 17 check that each line they edit is there exactly once and that each edit took.


## Change 19

FreeLing's `analyze` script (`src/main/sample_analyzer/analyze`, which must be FreeLing 4.2's by sha256) starts with `#!/bin/bash`. FreeBSD keeps bash in `/usr/local/bin`, so the line becomes `#!/usr/bin/env bash`, which finds the same bash on every other system.

## Change 20

FreeBSD, like macOS, has LLVM's C++ library, whose wide streams read bytes unless they are given a UTF-8 converter: FreeLing on FreeBSD read "está" as two bytes and two words. `src/libfreeling/util.cc` has six places of code for macOS (the converter on the standard streams and on every file, and the case of a letter taken from the locale); each `defined MACOSX` becomes `(defined MACOSX || defined __FreeBSD__)`, so FreeBSD uses the same code. Nothing changes on any other system.

## What it checks

The three files the name-class patch changes (`np.cc`, `np.h`, `nec.cc`) and the two the known-roots patch changes (`suffixes.cc`, `suffixes.h`) must be FreeLing 4.2's, by sha256, and every line it edits must be there exactly as in FreeLing 4.2; after the known-roots patch, `suffixes.cc` and `suffixes.h` must have the sha256 its README gives. The language and variant lists must be FreeLing 4.2's, the English, Portuguese and Argentine folders and the fifteen other configs must be there, and afterwards `data/` must hold only `common`, `config` and `es`, and `data/config` only `es-cl.cfg`, `es-old.cfg`, `es.cfg` and `ident.cfg` (FreeLing's language identifier, which `common/lang_ident` serves). Anything else stops it with a message and exit 1, so it never half-patches a different source. Run it once, on a freshly unpacked tree.

## The Windows fixes

| | File | The fix |
|---|---|---|
| 9a | `src/crfsuite/CMakeLists.txt` | crfsuite no longer defines `_MSC_VER` (only Microsoft's compiler does): with it, MinGW's headers give their inline functions ordinary definitions and the library does not link (multiple definition of `llabs`, `fabs` ...) |
| 9b | `src/crfsuite/crfsuite/crf/vecmath.h`, `lbfgs/arithmetic_sse_double.h`, `lbfgs/arithmetic_sse_float.h` | aligned memory with MinGW's `_aligned_malloc` and `_aligned_free`; MinGW has no `posix_memalign` |
| 9c | `src/libfreeling/CMakeLists.txt` | libfreeling also links ICU's i18n and data libraries under their Windows names (`ICU_IN_LIBRARY`, `ICU_DT_LIBRARY`), without which ICU's collator is not found |
| 9d | `src/libfreeling/util.cc` | the locale: libstdc++ on MinGW knows only "C", and FreeLing's `eng` stops every program; the C runtime gets the UTF-8 locale (it classifies the characters) and the C++ locale stays "C" |
| 9e | `src/libfreeling/util.cc` | the standard streams convert UTF-8 themselves, as on macOS, instead of the C runtime's wide mode (`_O_U8TEXT`), through which only Microsoft's streams write: with it FreeLing reads and writes nothing |
| 9f | `src/libfreeling/util.cc`, `src/libfreeling/dictionary.cc` | upper and lower case through ICU (`u_tolower`, `u_toupper`), which FreeLing already links: MinGW's C runtime changes the case of A to Z only, so the lowercase form of a capitalized Él, Ángel or Ñuñoa kept its capital; FreeLing looks words up in the dictionary by that form, and gives names it as their lemma (`Ñuñoa Ñuñoa NP00SP0` in place of `Ñuñoa ñuñoa NP00SP0`) |

Two more are build options, in the Windows job of `.github/workflows/packages.yml`: Boost linked dynamically (`-DBoost_USE_STATIC_LIBS=OFF`: CMake's default on Windows is static, and FreeLing asks for the dynamic libraries, which Boost refuses to mix), and every symbol of each DLL exported (`-Wl,--export-all-symbols`: dynet marks a few symbols for export, and GNU's linker then exports nothing else).

## Platform

Linux, macOS (with GNU sed first in `PATH`), and Windows in MSYS2's shell. bash, GNU sed, grep, patch, sha256sum.

## Tested

261203, version 1.7.0, on the source files of a freshly unpacked `FreeLing-src-4.2.tar.gz` (sha256 checked), with the data folders it deletes stood in by empty ones: every change applied, the seven files of the numbers-lemma patch came out with the sha256 of its README, and FreeLing was then built from the tree (GCC 13, `-DPORTABLE=ON`, no `-march=native` in dynet's flags) and checked with the Chilean data: the defaults and `--numlemma form` as `test-freeling.sh` 1.9.0 checks them. The 64-bit ARM paths were compiled on x86 with the x86 branch removed; the GitHub workflow builds them on ARM.

261119, version 1.5.0, on a freshly unpacked `FreeLing-src-4.2.tar.gz`: every change applied, the two new patches included, and the twelve files came out with the sha256 of their READMEs; with the two new patches given in the wrong order it stopped (the second does not apply before the first). The patched files were built into FreeLing with the name-class and known-roots changes (GCC 13) and tested as the two READMEs say. Not yet run by GitHub's workflow.

261116, version 1.3.0, on the source files of a freshly unpacked `FreeLing-src-4.2.tar.gz` (sha256 checked; `CMakeLists.txt`, `src/` and `data/config/`, with the language folders it deletes stood in by empty ones): every change applied, the known-roots patch included, and `suffixes.cc` and `suffixes.h` came out with the sha256 of the known-roots README; run a second time on the same tree, it stopped at once, as it should. The known-roots change was built into `libfreeling` with the name-class change and tested as its README says; the Windows fixes touch other files and are unchanged.

261113, version 1.1.0, on a freshly unpacked `FreeLing-src-4.2.tar.gz`: every change applied; FreeLing then configured, built and installed with only Spanish (`share/freeling/` holding `common`, `config` and `es`; FreeLing Old and es-cl the only variants), and analyzed with `es-cl.cfg`, `es-cl-19th-century.cfg` and `es-old.cfg`. A first attempt that expected the fourteen other language folders stopped at once, as it should: the source tarball carries only English and Portuguese besides Spanish.

261113, version 1.2.0: two fresh source trees patched here, one by 1.1.0 and one by 1.2.0, differ only in the seven files of the six Windows fixes (the three crfsuite headers and its `CMakeLists.txt`, libfreeling's `CMakeLists.txt`, `util.cc` and `dictionary.cc`); the Linux and macOS builds below confirm that none of it changes them. GitHub Actions run 43379595248 (branch windows-package-test, 261113): all 14 jobs passed. Windows (MSYS2 UCRT64, GCC) built with all six Windows fixes, and its package checks and the check of the zip from PowerShell passed; before fix 9f the Windows build lemmatized Ñuñoa as Ñuñoa, after it as ñuñoa, as on Linux and macOS. The five Linux builds and their tests on clean systems, and both macOS builds, passed unchanged. Run 43388088727 (261113), with the two Chilean test sentences, passed all 14 jobs as well.

261204, version 1.8.0: GitHub Actions run 47319945332 (Alpine Linux only): FreeLing built on Alpine 3.22 for x86-64 and 64-bit ARM, packaged with `make-apk.sh` and checked in a fresh Alpine container with no system ICU or Boost: every check of `test-freeling.sh` passed. The two runs before it failed the check, the first because the standard input was read as bytes (the streams lost their UTF-8 converter to `sync_with_stdio(false)`), the second because the data files were read as bytes (the global locale had no converter); change 18 fixes both. Run 47321540557 builds and checks every other system with the same tree.

## Changelog

- 1.9.0 (261205): change 20, FreeBSD reads and writes UTF-8 with macOS's code in `util.cc` (both have LLVM's C++ library); change 19, the `analyze` script starts with `#!/usr/bin/env bash` (FreeBSD keeps bash in `/usr/local/bin`); change 16 on Windows on ARM: dynet's aligned memory with `_aligned_malloc` and `_aligned_free`, since `_mm_malloc` exists only on x86 there too (MSYS2's CLANGARM64 failed with "use of undeclared identifier '_mm_malloc'").
- 1.8.0 (261204): change 18, the musl C library (Alpine Linux): the locale in `util.cc` (the C library set to `C.UTF-8`, the streams given a UTF-8 converter, as on macOS) and zstr's `strerror_r` chosen by the C library (`software/patches/freeling-4.2-musl-zstr.patch`, found beside the script); each takes effect only on musl, or chooses by the C library.
- 1.7.0 (261203): changes 14 to 17: the numbers-lemma patch from a sixth argument, the analysis levels of a config, 64-bit ARM, and the `PORTABLE` option with CMake 3.5 for dynet; the files they change checked by sha256 before, and the patch's after.
- 1.6.0 (261126): change 13: FreeLing Old's config names the parser's files where FreeLing 4.2 has them (`es/chunker/grammar-chunk.dat`, `es/dep_txala/dependences.dat`), so FreeLing Old parses; the config checked by sha256 before and after.
- 1.5.0 (261119): changes 11 and 12, the probability columns and the ambiguous multiwords, applied from a fourth and a fifth argument after the known-roots change, with their twelve files checked by sha256 before and after.
- 1.4.0 (261119): checks that FreeLing Old's `data/config/es-old.cfg` has compound analysis off, as FreeLing ships it (compound analysis off in every config, decided 261118); nothing in FreeLing Old is changed.
- 1.3.0 (261116): change 10, the known-roots change of the affix analysis, applied from a third argument after the Windows fixes, with `suffixes.cc` and `suffixes.h` checked by sha256 before and after; the patch paths are made absolute before the script changes folder.
- 1.2.0 (261113): the six Windows fixes (9a to 9f), each effective only on Windows with GCC.
- 1.1.0 (261113): Spanish only: the language list `es`, the variants `es/es-old` and `es/es-cl`; the English and Portuguese data, `es/es-ar` and the configs of the other languages deleted from the source tree.
- 1.0.0 (261112): first version.
