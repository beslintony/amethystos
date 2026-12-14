# OTA updates

AmethystOS uses the LineageOS `Updater` app with a project-owned metadata
endpoint and GitHub Releases for payloads. No server is required.

## Current status: manual updates (0.2.0 and newer)

Every signed build since `0.2.0` is larger than GitHub's **2 GiB per-asset
limit** (built-in GApps plus full system images), so releases are published as
three `*.zip.part*` assets instead of one zip.

The LineageOS Updater downloads exactly one URL (`files[0].url`) and verifies
its SHA-256 as a single file. It cannot reassemble split assets, so automatic
OTA is paused and [`ota/amethyst.json`](ota/amethyst.json) is intentionally an
empty array (`[]`). The Updater then reports "no updates" instead of offering a
download that cannot be verified.

Update by reassembling the parts and sideloading the result:

```bash
cat AmethystOS-0.6.2-20261213-amethyst.zip.part* \
  > AmethystOS-0.6.2-20261213-amethyst.zip
sha256sum -c SHA256SUMS.txt --ignore-missing
adb sideload AmethystOS-0.6.2-20261213-amethyst.zip
```

See [INSTALL.md](INSTALL.md). In-ROM OTA returns once a smaller payload (delta
OTA) or a host without the 2 GiB limit is in place.

## How it works

1. The Updater reads `lineage.updater.uri` (set by the product makefile).
2. It fetches a JSON array from that URL.
3. It compares `type` with `ro.lineage.releasetype` (`UNOFFICIAL`) and
   `version` with `ro.lineage.build.version` (`24.0`).
4. It downloads the zip from `files[0].url`, verifies the SHA-256 and the OTA
   signature, and installs it with the A/B updater.

The LineageOS 24.0 Updater requires **HTTPS** and the metadata URL must return
the JSON directly (its OkHttp client has redirects disabled). GitHub Pages
serves the JSON with a direct `200`.

The payload URL may redirect. GitHub Releases redirects to a signed
`release-assets.githubusercontent.com` URL that supports HTTP range requests;
the download client follows redirects, so this works. The signed asset URL
expires after about an hour, but it is generated at download time.

## Endpoint

```text
https://beslintony.github.io/amethystos/ota/amethyst.json
```

It is stored in this repository at [`docs/ota/amethyst.json`](ota/amethyst.json)
and published by GitHub Pages from the `/docs` directory on `main`.

The Updater JSON shape for a single-asset release:

```json
[
  {
    "datetime": 1797200778,
    "files": [
      {
        "filename": "AmethystOS-<version>-<date>-amethyst.zip",
        "ota_property_files": "payload_metadata.bin:...",
        "sha256": "<64 hex characters>",
        "size": 1234567890,
        "url": "https://github.com/beslintony/amethystos/releases/download/v<version>/AmethystOS-<version>-<date>-amethyst.zip"
      }
    ],
    "type": "UNOFFICIAL",
    "version": "24.0"
  }
]
```

`scripts/ota_json.py` builds this from a signed zip, including the
`ota-property-files` value from `META-INF/com/android/metadata`. Use it only
when the zip is a single asset of at most 2 GiB; otherwise keep the feed empty
and publish split parts.

## GitHub Pages setup (one time)

```bash
gh api --method POST repos/beslintony/amethystos/pages \
  -f 'source[branch]=main' -f 'source[path]=/docs'
gh api repos/beslintony/amethystos/pages --jq .html_url
```

If Pages is already enabled, use `PUT` instead of `POST`.

## Verify the endpoint

```bash
curl -fsSL https://beslintony.github.io/amethystos/ota/amethyst.json \
  | python3 -m json.tool
```

With split-asset releases this prints `[]`. On a device, **Settings → System →
System updates → Check for updates** should finish without an error and report
that no update is available.

## Rollback

Keep the previous release zip and its `recovery.img`. A/B updates can be rolled
back by sideloading the older zip in recovery, but a downgrade may require
`fastboot --set-active` to the other slot or a data wipe. Never downgrade
firmware below the anti-rollback value.

## Failure modes

| Symptom | Cause |
|---|---|
| "The update check failed" | Metadata URL is not HTTPS, returns a redirect, or Pages is not deployed. |
| No update shown | Expected while the feed is `[]` because releases exceed 2 GiB; sideload manually. |
| Update downloads but verification fails | The zip is truncated, split parts were not reassembled, or the OTA signature does not match the installed build's key. |
| Update installs but does not boot | Wrong firmware base or a key change without a data wipe. |
