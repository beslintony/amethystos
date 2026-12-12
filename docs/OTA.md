# OTA updates

AmethystOS uses the LineageOS `Updater` app with a project-owned metadata
endpoint and GitHub Releases for the payload. No server is required.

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

The Updater JSON:

```json
[
  {
    "datetime": 1797110400,
    "files": [
      {
        "filename": "AmethystOS-0.1.0-20261213-amethyst.zip",
        "ota_property_files": "payload_metadata.bin:...",
        "sha256": "...",
        "size": 2345678901,
        "url": "https://github.com/beslintony/amethystos/releases/download/v2026.12.13/AmethystOS-0.1.0-20261213-amethyst.zip"
      }
    ],
    "type": "UNOFFICIAL",
    "version": "24.0"
  }
]
```

`scripts/ota_json.py` builds this from the signed zip, including the
`ota-property-files` value from `META-INF/com/android/metadata`.
`scripts/release.sh` publishes the asset, writes the JSON, and pushes it.

## GitHub Pages setup (one time)

```bash
gh api --method POST repos/beslintony/amethystos/pages \
  -f 'source[branch]=main' -f 'source[path]=/docs'
gh api repos/beslintony/amethystos/pages --jq .html_url
```

If Pages is already enabled, use `PUT` instead of `POST`.

## Verify an OTA

```bash
curl -fsSL https://beslintony.github.io/amethystos/ota/amethyst.json \
  | python3 -m json.tool
```

On the device, open **Settings → System → System updates → Check for updates**.
The first check after a release may take a few minutes while Pages deploys.

To test the installer without waiting for a new build, bump
`TARGET_UNOFFICIAL_BUILD_ID`, build, publish, and refresh on the device. The
Updater requires a newer `datetime` than the installed build.

## Rollback

Keep the previous release zip and its `recovery.img`. A/B updates can be rolled
back by sideloading the older zip in recovery, but a downgrade may require
`fastboot --set-active` to the other slot or a data wipe. Never downgrade
firmware below the anti-rollback value.

## Failure modes

| Symptom | Cause |
|---|---|
| "The update check failed" | Metadata URL is not HTTPS, returns a redirect, or Pages is not deployed. |
| Update downloads but verification fails | The zip is truncated or the OTA signature does not match the installed build's key. |
| No update shown | `type`/`version` mismatch, or the release `datetime` is not newer. |
| Update installs but does not boot | Wrong firmware base or a key change without a data wipe. |
