# Building AmethystOS

These instructions assume a Linux build host. Windows is not supported. WSL2
may work, but it is not the supported path.

AmethystOS is a thin product layer over the upstream LineageOS 24.0 device
tree. The heavy lifting (kernel kit, vendor blobs, hardware fixes) comes from
the `Daxandere` trees, forked under `beslintony` and pinned in
[`manifests/amethyst.xml`](../manifests/amethyst.xml).

## 1. Host requirements

| Resource | Minimum | Recommended |
|---|---|---|
| CPU | 8 vCPU | 16+ vCPU |
| RAM | 32 GB + 32 GB swap | 64 GB |
| Disk | 400 GB SSD | 500 GB–1 TB NVMe |
| OS | Ubuntu 22.04/24.04 | Ubuntu 24.04 LTS or newer |

This project was first built on 16 cores / 59 GB RAM / ~1 TB free. Soong and
Ninja can exceed 32 GB of RAM; use `-j12` or `-j16` on a 32 GB host.

The JDK is **not** installed manually: LineageOS ships `prebuilts/jdk/jdk21`.
Do not install a PPA JDK.

### Packages

```bash
sudo apt update
sudo apt install -y \
  bc bison build-essential ccache curl erofs-utils flex g++-multilib \
  gcc-multilib git git-lfs gnupg gperf imagemagick kmod lib32readline-dev \
  lib32z1-dev libdw-dev libelf-dev libgnutls28-dev libsdl1.2-dev libssl-dev \
  libxml2-utils lz4 lzop pngcrush protobuf-compiler python3-protobuf \
  python-is-python3 rsync schedtool squashfs-tools unzip xsltproc xxd zip \
  zlib1g-dev
```

On Ubuntu 25.10+ `libxml2` is `libxml2-16`; the package list above works on
26.04 without it because `libxml2-utils` pulls the right runtime.

## 2. Sync

```bash
git clone https://github.com/beslintony/amethystos
cd amethystos
./scripts/sync.sh
```

`sync.sh` does the equivalent of:

```bash
mkdir -p ~/android/amethyst/lineage-24.0
cd ~/android/amethyst/lineage-24.0
repo init -u https://github.com/LineageOS/android.git -b lineage-24.0 --git-lfs
git clone -b main https://github.com/beslintony/amethystos .repo/local_manifests
cp .repo/local_manifests/manifests/amethyst.xml .repo/local_manifests/amethyst.xml
repo sync -c -j8 --no-clone-bundle --no-tags
```

The first sync is roughly 100+ GB and can take hours. Use a wired connection
and enough disk. Later syncs are incremental.

## 3. Keys

Generate the release keys once:

```bash
./scripts/keys.sh
```

The default key directory is `~/.amethystos/keys`. The script links it to
`$SRC/vendor/lineage-priv/keys`, which LineageOS already looks for. See
[SIGNING.md](SIGNING.md) for custody and rotation.

Builds without keys fall back to AOSP test-keys. They work, but Play Protect
and banking apps will not trust them, and every update must use the same
throwaway keys. Do not publish test-key builds.

## 4. Build

```bash
./scripts/build.sh
```

This runs:

```bash
cd ~/android/amethyst/lineage-24.0
source build/envsetup.sh
lunch amethystos_amethyst-cp2a-user
m -j$(nproc --all) bacon
```

Useful variants:

```bash
VARIANT=userdebug ./scripts/build.sh
JOBS=12 ./scripts/build.sh
BUILD_ID=rc1 ./scripts/build.sh
```

The release config `cp2a` comes from
`vendor/lineage/vars/aosp_target_release`; do not hardcode a different release.

### Output

```text
out/target/product/amethyst/
├── lineage-24.0-<date>-UNOFFICIAL-AmethystOS-amethyst.zip
├── boot.img
├── init_boot.img
├── recovery.img
├── vendor_boot.img
├── dtbo.img
└── super_empty.img
```

The ZIP is the installation artifact. Use the `recovery.img` from the same
build. See [INSTALL.md](INSTALL.md).

## 5. Verify the build

```bash
product=out/target/product/amethyst
grep -E '^ro\.build\.(type|tags)=' "$product/system/build.prop"
grep -E 'lineage\.updater\.uri|ro\.amethystos' "$product/product/build.prop"
```

Expected: `ro.build.type=user`, `ro.build.tags=release-keys`, and the
AmethystOS updater URI. Verify the OTA certificate matches the release key:

```bash
unzip -p "$product"/lineage-24.0-*-UNOFFICIAL-AmethystOS-amethyst.zip \
  META-INF/com/android/otacert | openssl x509 -noout -fingerprint -sha256
openssl x509 -in vendor/lineage-priv/keys/releasekey.x509.pem -noout -fingerprint -sha256
```

## 6. Common problems

| Symptom | Fix |
|---|---|
| OOM killed | Lower `JOBS`, add swap/zram, or use a bigger host. |
| `Invalid lunch combo` | Check `vendor/lineage/vars/aosp_target_release`; use `lunch amethystos_amethyst-<release>-user`. |
| Missing blob / `neverallow` | The vendor tree is incomplete or a blob needs a sepolicy rule. Re-sync; add rules in the device tree, do not disable the check. |
| Missing `vendor/lineage-priv/keys` | Run `./scripts/keys.sh` or link the key directory. |
| Kernel header / `linux/msm_ipa.h` | Keep `OUT_DIR` unset. Do not use an alternate output directory. |
| Duplicate path from `repo` | Do not declare the Qualcomm CAF projects; LineageOS `snippets/lineage.xml` already provides them. |
