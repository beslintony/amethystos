# Release checklist

## 1. Prepare

- [ ] Upstream sync is merged and `repo sync` is clean.
- [ ] `manifests/amethyst.xml` points at the intended revisions.
- [ ] Release keys are present and backed up.
- [ ] `ro.amethystos.version` in `amethystos_amethyst.mk` is bumped.
- [ ] Changelog entry is written.

## 2. Build

```bash
./scripts/sync.sh
VARIANT=user ./scripts/build.sh
```

## 3. Verify

```bash
product=out/target/product/amethyst
zip="$(ls -1 "$product"/lineage-24.0-*-UNOFFICIAL-AmethystOS-amethyst.zip | tail -1)"

grep -E '^ro\.build\.(type|tags)=' "$product/system/build.prop"
unzip -p "$zip" META-INF/com/android/otacert \
  | openssl x509 -noout -fingerprint -sha256
openssl x509 -in vendor/lineage-priv/keys/releasekey.x509.pem \
  -noout -fingerprint -sha256
sha256sum "$zip" "$product/recovery.img"
```

- [ ] `ro.build.type=user`
- [ ] `ro.build.tags=release-keys`
- [ ] OTA certificate == release key
- [ ] Zip and recovery hashes recorded

## 4. Test

- [ ] Clean flash and [TESTING.md](TESTING.md) matrix pass.
- [ ] Sideloading the reassembled zip over the previous release boots and keeps data.
- [ ] Recovery and firmware match the build.

## 5. Publish

```bash
AMETHYSTOS_VERSION=<version> NOTES_FILE=docs/CHANGELOG.md \
  ./scripts/release.sh "$zip" "v<version>"
```

`release.sh`:

1. copies the zip to `dist/AmethystOS-<version>-<date>-amethyst.zip` and runs
   `verify-build.sh`
2. if the zip is **2 GiB or smaller**, uploads it as one asset and writes a
   feed entry with `scripts/ota_json.py` so the in-ROM Updater can install it
3. if it is larger (current GApps builds), splits it into `*.zip.part*`,
   uploads the parts plus `recovery.img`, `vendor_boot.img` and
   `SHA256SUMS.txt`, and writes `[]` to `docs/ota/amethyst.json` — the Updater
   cannot reassemble parts, so a populated feed would advertise a download that
   cannot be verified
4. commits and pushes the feed change

For a single-asset release, install it from the Updater. For split assets,
reassemble and sideload it as described in [INSTALL.md](INSTALL.md).

## 6. Verify the endpoint

```bash
curl -fsSL https://beslintony.github.io/amethystos/ota/amethyst.json \
  | python3 -m json.tool
```

For split-asset releases:

- [ ] Feed is a top-level array and prints `[]`
- [ ] Pages serves it with a direct `200`
- [ ] The landing page shows the new version and release link
- [ ] **Settings → System → System updates → Check for updates** reports no update without an error

For a single-asset release:

- [ ] `type` is `UNOFFICIAL` and `version` is `24.0`
- [ ] `sha256` and `size` match the artifact
- [ ] `url` is HTTPS and the asset downloads
- [ ] The Updater shows the new build, downloads, installs and boots
- [ ] Data and settings survive

Manual path (always verify for split assets):

- [ ] `cat` parts + `sha256sum -c SHA256SUMS.txt --ignore-missing` passes
- [ ] Sideload in recovery completes without `EBUSY`
- [ ] Recovery shows the real battery percentage and charging status

## 7. Announce

Include:

- release tag and download link
- sha256 of the zip
- firmware base (`OS3.0.307.0.WOPMIXM`)
- key fingerprint
- known issues
- whether a data wipe is required (key change or firmware change)
