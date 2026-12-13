---
name: amethystos-release-and-ota
description: >-
  Publish signed AmethystOS releases to GitHub Releases (beslintony/amethystos), handle the
  2 GiB single-asset split limit, update SHA256SUMS, and maintain OTA metadata and incremental
  delta zips. Use when publishing a new version, replacing release assets, or updating OTA feeds.
---

# AmethystOS Release & OTA Publishing

## GitHub Releases 2.00 GiB Single-Asset Cap

Builds with built-in MindTheGapps (`cinnamonbun`) + 7 Google Material You apps are ~2.4 GiB and fail `gh release create/upload` with `HTTP 422` if uploaded as a single file (`>= 2,147,483,648` B).

Always split zips >2 GiB into `1100M` chunks:

```bash
VER="0.6.2"
DATE="20261213"
REL="/home/bax/android/amethyst/releases/$VER"
STAGE="$REL/gh-stage"
rm -rf "$STAGE" && mkdir -p "$STAGE"

split -b 1100M "$REL/AmethystOS-$VER-$DATE-amethyst.zip" "$STAGE/AmethystOS-$VER-$DATE-amethyst.zip.part"
cp -f "$REL/recovery.img" "$STAGE/recovery.img"
(
  cd "$STAGE"
  sha256sum AmethystOS-$VER-$DATE-amethyst.zip.part* recovery.img > SHA256SUMS.txt
  echo "" >> SHA256SUMS.txt
  echo "# Reassembled full OTA zip:" >> SHA256SUMS.txt
  grep "AmethystOS-$VER-$DATE-amethyst.zip" "$REL/SHA256SUMS" >> SHA256SUMS.txt
)

gh release create "v$VER" \
  "$STAGE"/AmethystOS-$VER-$DATE-amethyst.zip.part* \
  "$STAGE/recovery.img" \
  "$STAGE/SHA256SUMS.txt" \
  --repo beslintony/amethystos \
  --title "AmethystOS $VER — <Short Subtitle>" \
  --notes-file "$STAGE/NOTES.md"
rm -rf "$STAGE"
```

- Always include reassembly instructions in release notes (`cat AmethystOS-*.zip.part* > AmethystOS-...zip && sha256sum -c SHA256SUMS.txt --ignore-missing`).
- To replace an asset on an existing release without deleting the tag, use `gh release upload "v$VER" <files> --repo beslintony/amethystos --clobber` and update `SHA256SUMS.txt`.

## OTA Feed & Incremental Deltas

- Updater endpoint: `https://beslintony.github.io/amethystos/ota/amethyst.json` (served from `amethystos/docs/ota/amethyst.json`).
- **Critical:** LineageOS Updater requires a direct single-file zip URL in `amethyst.json` — split `.part*` GitHub assets cannot be fed directly to Updater. Use `scripts/make-incremental-ota.sh` to generate ~100–250 MB signed delta OTA zips (well under GitHub's 2 GiB cap) when publishing to the live Updater feed.
- Keep `ro.lineage.version` (`24.0-...`) and `ro.lineage.build.version` (`24.0`) intact so `vendor/lineage/prebuilt/common/bin/backuptool_ab.sh` preserves MindTheGapps across A/B OTAs.
