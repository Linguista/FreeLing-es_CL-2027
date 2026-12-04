# freeling-4.2-musl-zstr_README.md

Documents `freeling-4.2-musl-zstr.patch`, the half of change 18 of `packaging/patch-freeling.sh` that is a patch file: FreeLing 4.2's bundled zstr library on the musl C library (Alpine Linux). License: GNU Affero General Public License, version 3 or later, as FreeLing itself.

| File | What it is |
|---|---|
| `freeling-4.2-musl-zstr.patch` | the change, as a unified diff against FreeLing 4.2 (`FreeLing-src-4.2.tar.gz` of `https://github.com/TALP-UPC/FreeLing/releases/tag/4.2`) |
| `freeling-4.2-musl-zstr_README.md` | this file |

| File | FreeLing 4.2 (sha256) | With the change (sha256) |
|---|---|---|
| `src/zstr/strict_fstream.hpp` | `7506386f84873f6e10af8dec58a148b94b24778a9a08ad35cc74cae2553aab0a` | `a1e691a36e476807dff043abfde342c446162fee435e142f64bb23f500efcfdd` |

The patch itself: `db19c8afc9149d384124608cf3690145526402a50b8d7d1986459c8cac4c100c`.

## Purpose

FreeLing 4.2 did not build on the musl C library. zstr chose between the two kinds of `strerror_r` by `_GNU_SOURCE`, which g++ always defines, so on musl it took the GNU kind, which returns a `char *`, while musl's `strerror_r` is the POSIX kind, which returns an `int`: the build stopped. The same function then looked for a terminating zero in the GNU kind's copy, which holds none, and cut the string there, which threw `std::length_error` whenever a file could not be opened.

## What it changes

The GNU kind is taken only with the GNU C library (`__GLIBC__` and `_GNU_SOURCE`); every other C library (musl, macOS's) takes the POSIX kind. The message is cut only where a zero is found. With the GNU C library, macOS and Windows nothing changes. It is FreeLing Multilingual's change of the same file (its section 13, "Alpine Linux and the musl C library").

The other half of change 18, in `src/libfreeling/util.cc`, is made by `patch-freeling.sh` itself: on musl, whose C++ library knows no named locales and whose classic locale reads bytes, the C library is set to `C.UTF-8` and the standard streams get a UTF-8 converter, as on macOS.

## Applying

`packaging/patch-freeling.sh` applies it, from `../software/patches/` beside itself, after checking the file is FreeLing 4.2's, and checks the result by sha256. By hand, in an unpacked FreeLing 4.2 source tree:

```bash
patch -p1 --forward --batch < freeling-4.2-musl-zstr.patch
```

## Verifying

Built and checked on Alpine Linux 3.22 for x86-64 and 64-bit ARM by the job `alpine` of `.github/workflows/packages.yml`; the other systems' builds are unchanged by it.

## Changelog

- 1.0.0 (261204): first version.
