# Upstreams and fork syncing

Each forked tree keeps an `upstream` remote pointing at the project it was
forked from. Our branch only adds the AmethystOS-specific commits.

## Device tree

```bash
cd ~/android/amethyst/android_device_xiaomi_amethyst
git remote add upstream https://github.com/Daxandere/android_device_xiaomi_amethyst 2>/dev/null || true
git fetch upstream
git merge upstream/lineage-24.0
git push origin lineage-24.0
```

Our commits (keep them at the tip):

- `amethyst: add AmethystOS product and optional camera/ViPER hooks`

## Kernel kit and vendor blobs

```bash
for repo in android_device_xiaomi_amethyst-kernel proprietary_vendor_xiaomi_amethyst; do
  cd ~/android/amethyst/$repo
  git remote add upstream https://github.com/Daxandere/$repo 2>/dev/null || true
  git fetch upstream
  git merge upstream/lineage-24.0
  git push origin lineage-24.0
  cd ..
done
```

## Dolby

```bash
cd ~/android/amethyst/android_hardware_dolby
git remote add upstream https://github.com/Daxandere/android_hardware_dolby 2>/dev/null || true
git fetch upstream
git merge upstream/17.0-everpal
git push origin 17.0-everpal
```

## ViPER4Android

```bash
cd ~/android/amethyst/packages_apps_ViPER4AndroidFX
git remote add upstream https://github.com/BluedMC-Amethyst/packages_apps_ViPER4AndroidFX 2>/dev/null || true
git fetch upstream
git merge upstream/seventeen
git push origin seventeen
```

MIUI Camera is not built. Its old forks remain on GitHub for reference only.
When the Aperture profile fork exists, pin it at `packages/apps/Aperture`.

## After syncing forks

```bash
cd /path/to/amethystos
./scripts/sync.sh
./scripts/build.sh
```

Record the resolved manifests for a release:

```bash
cd ~/android/amethyst/lineage-24.0
repo manifest -r -o /path/to/amethystos/manifests/pinned-$(date +%F).xml
```

## Drop-in replacements

If an upstream tree disappears or the fork is abandoned:

1. Point the matching `<project>` in `manifests/amethyst.xml` at a maintained
   fork.
2. Keep the same path (`device/xiaomi/amethyst`, `vendor/xiaomi/amethyst`, …).
3. Re-sync and rebuild; do not change the device tree path or product name.
