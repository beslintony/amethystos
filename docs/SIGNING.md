# Signing

Published AmethystOS builds are built as `user` and signed with project release
keys. Test-key builds work for local testing, but they are not publishable.

## 1. Generate the keys

```bash
./scripts/keys.sh
```

By default the keys live in `~/.amethystos/keys` and are linked into
`$SRC/vendor/lineage-priv/keys`, which LineageOS already loads through
`vendor/lineage/config/common.mk`.

The script creates the full set LineageOS expects:

| Key | Signs |
|---|---|
| `releasekey` | Default certificate (`PRODUCT_DEFAULT_DEV_CERTIFICATE`) |
| `platform` | `Settings`, `framework-res`, system providers |
| `shared` | Packages sharing a `sharedUserId` |
| `media` | Media stack |
| `networkstack` | `NetworkStack` and updatable modules |
| `sdk_sandbox` | SDK sandbox packages |
| `bluetooth` | Bluetooth stack modules |
| `nfc` | `NfcNci` and the NFC apex |
| `testkey`, `release` | Referenced by `system/sepolicy/private/keys.conf` |

`keys.mk` contains:

```make
PRODUCT_DEFAULT_DEV_CERTIFICATE := vendor/lineage-priv/keys/releasekey
```

## 2. Custody

- Keep at least two offline copies of `~/.amethystos/keys` (encrypted disk,
  password manager attachment, or a hardware token).
- Never commit `.pk8`, `.x509.pem`, or `keys.mk` to any repository.
- Record the SHA-256 fingerprint of `releasekey.x509.pem` in the release notes.
- Losing the keys means installed phones cannot take an update without a data
  wipe.
- Treat the key directory as the most sensitive artifact in the project; it is
  more important than any build output.

Verify a copy:

```bash
sha256sum ~/.amethystos/keys/* > SHA256SUMS.txt
sha256sum -c SHA256SUMS.txt
openssl x509 -in ~/.amethystos/keys/releasekey.x509.pem -noout -fingerprint -sha256
```

## 3. Build signed

```bash
./scripts/build.sh          # VARIANT=user by default
```

## 4. Verify

```bash
product=out/target/product/amethyst

grep -E '^ro\.build\.(type|tags)=' "$product/system/build.prop"
# ro.build.type=user
# ro.build.tags=release-keys

apksigner verify --print-certs "$product/product/priv-app/Settings/Settings.apk"
openssl x509 -in vendor/lineage-priv/keys/releasekey.x509.pem -noout -fingerprint -sha256

unzip -p "$product"/lineage-24.0-*-UNOFFICIAL-AmethystOS-amethyst.zip \
  META-INF/com/android/otacert | openssl x509 -noout -fingerprint -sha256
```

The APK certificate, OTA certificate and release key fingerprint must match.

AVB is separate: the boot chain keeps the AOSP test AVB key from
`BoardConfig.mk`, because an unlocked bootloader already shows the orange
verified-boot state.

## 5. Rotating keys

A platform-certificate change means an installed phone cannot keep its data.
To move to new keys:

1. Flash the recovery from the new build.
2. Format data in recovery.
3. Sideload the new zip.

Document the rotation in the release notes. Never publish two builds with
different keys under the same version series.

## 6. Emergency: test-key build already installed

If a phone is running a test-key build, the first release-key build requires a
data wipe. Back up, flash the matching recovery, format data, and sideload.
