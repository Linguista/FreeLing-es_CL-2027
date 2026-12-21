# install-data_README.md

Documents `install-data.sh` 1.5.0.

## Purpose

Puts FreeLing es-CL 2027's data into an installed FreeLing 4.2: the 28 Chilean files over FreeLing's own (the 2027, informal and 19th-century data, the name recognizer and classifier files, the affix rules `es/afixos.dat` with the clitic rules restricted, `es/afixos-chilean-prefixes.dat` with the Chilean prefixes split off as well (read only when asked for, with `--fafx`), the configs `es-cl.cfg`, `es-cl-informal.cfg` and `es-cl-19th-century.cfg`), removes FreeLing's Chilean city list (`common/nec/cities-CL.dat`, which the Chilean `cities.dat` merges), and makes `es/locucions.dat`, the multiword file FreeLing Old reads, a link to `es-cl/locucions.dat`. On Windows (MSYS2, the Windows build), where the package is a zip and a zip holds no symbolic links, it is a copy of `es-cl/locucions.dat` instead. `build-freeling.sh` (the Linux packages) and the macOS and Windows jobs of `.github/workflows/packages.yml` run it.

## Usage

From anywhere:

```bash
packaging/install-data.sh /usr/local/share/freeling
```

The argument is FreeLing's installed data folder; it must hold `es/es-cl` and `config`.

## Exit codes

0 done; 1 the folder is not FreeLing's data folder; anything else is the failing command's own code (the script stops at the first error).

## Platform

Linux, macOS, and Windows in MSYS2's shell. bash, cp, chmod, ln, uname.

## Tested

261221, version 1.5.0: the file list checked against the release of `freeling_escl_build.py` 2.30.0: all 28 files are in it. To be run by GitHub's workflow with the next release.

261116, version 1.3.0: the file list checked against the release of `freeling_escl_build.py` 2.14.0 (built on the test tree): all 20 files are in it, `es/es-cl/informal/dicc.src` and `config/es-cl-informal.cfg` among them. Not yet run by GitHub's workflow.

261116, version 1.2.0, on a copy of an installed FreeLing's data folder with the release of `freeling_escl_build.py` 2.11.0: the 18 files copied, `es/afixos.dat` equal to the release's, `es/locucions.dat` the link. Not yet run by GitHub's workflow.

261113, version 1.1.0: GitHub Actions run 43379595248 (branch windows-package-test, 261113): all 14 jobs passed. On Windows `es/locucions.dat` was copied from `es-cl/locucions.dat` and checked identical; on Linux and macOS it is a link, as before. Run 43388088727 (261113), with the two Chilean test sentences, passed all 14 jobs as well.

## Changelog

- 1.5.0 (261221): `es/afixos-chilean-prefixes.dat`, the affix rules with the Chilean prefixes split off, is installed too, so that the packages can split them (`--fafx`, or `freeling.py --split-prefixes`); until now only the deploy of the product folder installed it: 28 files. The header's description rewrapped.
- 1.4.0 (261119): the files of `freeling_escl_build.py` 2.16.0: the 19th-century files from `es/es-cl/19th-century/` (was `historical/`), the new config `config/es-cl-speech.cfg`, `config/es-cl-conll-columns.cfg`, the four user maps `es/es-cl/usermap/*.dat` and `es/es-cl/stand-ins.tsv`: 27 files.
- 1.3.0 (261116): the informal dictionary `es/es-cl/informal/dicc.src` and its config `config/es-cl-informal.cfg` (decided 261116) are installed with the other Chilean files: 20 files.
- 1.2.0 (261116): `es/afixos.dat` (the clitic rules restricted, decided 261116) is installed with the other Chilean files: 18 files.
- 1.1.0 (261113): Windows: `es/locucions.dat` is a copy of `es-cl/locucions.dat` (a zip holds no symbolic links).
- 1.0.0 (261113): first version.
