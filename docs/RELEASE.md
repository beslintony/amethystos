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
- [ ] OTA from the previous release installs and boots.
- [ ] Recovery and firmware match the build.

## 5. Publish

```bash
SECURITY_PATCH="$(adb shell getprop ro.build.version.security_patch)" \
NOTES_FILE=docs/CHANGELOG.md \
./scripts/release.sh "$zip" "v$(date -u +%Y.%m.%d)"
```

`release.sh`:

1. copies the zip to `dist/AmethystOS-<version>-<date>-amethyst.zip`
2. creates/updates the GitHub release and uploads the asset
3. writes `docs/ota/amethyst.json`
4. commits and pushes the OTA metadata

## 6. Verify the OTA endpoint

```bash
curl -fsSL https://beslintony.github.io/amethystos/ota/amethyst.json \
  | python3 -m json.tool
```

- [ ] JSON is a top-level array
- [ ] `type` is `UNOFFICIAL`
- [ ] `version` is `24.0`
- [ ] `sha256` and `size` match the artifact
- [ ] `url` is HTTPS and the asset downloads

On a device running the previous release:

- [ ] **Settings → System → System updates → Check for updates** shows it
- [ ] Download completes
- [ ] Install and reboot succeed
- [ ] Data and settings survive

## 7. Announce

Include:

- release tag and download link
- sha256 of the zip
- firmware base (`OS3.0.307.0.WOPMIXM`)
- key fingerprint
- known issues
- whether a data wipe is required (key change or firmware change)
