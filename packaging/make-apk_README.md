# make-apk_README.md

Documents `make-apk.sh` 1.1.0, which makes the Alpine Linux package of FreeLing es-CL 2027.

## Purpose

Packages made by nfpm are refused by Alpine's apk ("package file format error"), so the Alpine package is made by Alpine's own packager, abuild, from what `build-freeling.sh` left in the repository: `pkgroot/` (everything installed, in `/opt/freeling-es-cl-2027`) and `pkgdeps.txt` (the Alpine packages of the system libraries FreeLing still needs: the C++ runtime, zlib). FreeLing is built with `PREFIX=/opt/freeling-es-cl-2027 RELOCATABLE=yes`, so its own ICU and Boost are found relative to each file and nothing is registered with the system (musl has no ldconfig cache). Each program also gets a two-line script in `/usr/local/bin`, which is on every shell's PATH on Alpine, that runs it in `/opt` by its full path (a symbolic link would not do: FreeLing's `analyze` finds its data from the folder it is run from), so `analyze` works from anywhere, as with the other Linux packages, whose programs are in `/usr/local/bin` themselves.

## Usage

Run as root in an Alpine container, from the repository root, after `build-freeling.sh` (the job `alpine` of `.github/workflows/packages.yml` does both):

```bash
PREFIX=/opt/freeling-es-cl-2027 RELOCATABLE=yes packaging/build-freeling.sh FreeLing-src-4.2.tar.gz
APK_WORK=/mnt packaging/make-apk.sh 2612040 x86_64 /mnt/apk
```

| Argument | |
|---|---|
| RELEASE | apk's package release, a number (the workflow turns the release tag into one: 261203 is 2612030, 261203b 2612032) |
| ARCH | `x86_64` or `aarch64` |
| OUTDIR | where the package and the public key are left |
| `APK_WORK` | where abuild works (it holds a copy of everything packaged); by default `/tmp` |
| `APK_PRIVATE_KEY` | the permanent signing key, in PEM form (the repository secret of that name) |
| `APK_KEY_NAME` | its name; by default `linguista-freeling-es-cl.rsa` |

The package is `freeling-es-cl-alpine-4.2.0-rRELEASE-ARCH.apk` (Alpine's own names carry no architecture, and both are attached to the same release).

## The signing key

With `APK_PRIVATE_KEY` the package is signed with that permanent key; when `packaging/linguista-freeling-es-cl.rsa.pub` is in the repository, the key must be its private half, or nothing is made. Without it, a key is made for this build alone (`builder-XXXXXXXX.rsa`), and the package is installed with `apk add --allow-untrusted`. Either way the public half is left beside the package, under the name apk looks for.

## Platform

Alpine Linux (in a container), as root; bash.

## Changelog

- 1.1.0 (261204): a script in `/usr/local/bin` for each program, which runs it in `/opt/freeling-es-cl-2027` by its full path, so the programs are on every shell's PATH (a symbolic link would not do: `analyze` finds its data from the folder it is run from).
- 1.0.0 (261204): first version, from FreeLing Multilingual's `make-apk.sh` 1.1.1: one package, FreeLing in `/opt/freeling-es-cl-2027`.
