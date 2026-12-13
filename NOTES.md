# bronco on Halcyon 17.0 — what is ported and what is not

Trees (all at upstream tip when this was written):

| path | upstream | branch |
|---|---|---|
| Halcyon 17.0 | `halcyonproject/manifest` | `17.0` |
| device stack | LineageOS bronco, sm8475-common, sm8475{,-modules,-devicetrees}, hardware/motorola | `lineage-24.0` |
| blobs | TheMuppets `proprietary_vendor_motorola_{bronco,sm8475-common}` | `lineage-24.0` |

## Patch matrix

| patch | why |
|---|---|
| `kernel-sm8475` | advertises the real `android12-5.10` KMI instead of `android13-0` |
| `kernel-sm8475-modules` | dt2w sysfs node, DSI panel/HBM bookkeeping |
| `device-sm8475-common` | `BOARD_USES_DOUBLE_TAP_CTRL`, typec `genfs_contexts` for USB-C role switch, `vendor.display.disable_dynamic_fps` |
| `device-bronco` | `PRODUCT_OTA_ENFORCE_VINTF_KERNEL_REQUIREMENTS := false` (the KMI does not satisfy the A17 FCM), brightness-nits and SystemUI dimens overlays |
| `frameworks-av-codec2` | bronco's `IComponentStore/default2` (Qualcomm audio HAL) implements no `IConfigurable`; Halcyon's client `CHECK`s on that and SIGABRTs at media init |

Not ported, deliberately: the Infinity X `frameworks/base` patch (Halcyon has no
`RefreshRateTile`/`DisplayRefreshRateController` and no `canPerformKeyAction`), its `Settings`
refresh-rate preferences, and its Updater feed strings (Halcyon's updater is
`packages/halcyon/apps/Updater` with its own feed schema).

## What apply.sh also fixes

Halcyon has no `vendor/lineage`, so the device tree's Lineage SDK dependencies are satisfied
from the device tree (`device/lineage-sdk-compat/`), and three build-time conflicts are
resolved: the duplicate `org.lineageos.lib.phone` between `lineage-sdk/lib` and Halcyon's
Dialer, `//lineage-sdk` visibility on `services.impl`, and the Android 17 API drift in
`lineage-sdk` (`LockPatternUtils.getBoolean/setBoolean` are private,
`DevicePolicyManager.requireSecureKeyguard()` is gone).

`WITH_GMS` decides GApps: unset builds the vanilla image, `WITH_GMS=true` pulls Halcyon's
Pixel-extracted GMS payload (`vendor/gms`). Addon.d survives OTAs because `backuptool_ab.sh`
gates on `ro.halcyon.version`, which this product sets.

## Build prerequisites

```bash
doas swapon /path/to/swapfile        # soong analysis peaks around 27 GB
doas systemctl mask systemd-oomd     # kills the build container at 90% RAM+swap
```

Halcyon's `build/make/envsetup.sh` has no ccache auto-enable block, so `USE_CCACHE`,
`CCACHE_DIR` and `CCACHE_MAXSIZE` have to be exported by hand.

## Flash checklist

1. `fastboot getvar current-slot` before and after every flash — the bootloader switches
   A/B silently after repeated failed boots.
2. `device/qcom/taro-kernel/dtbs/` must carry the DTBs exactly as in the booting
   `vendor_boot` (2 × 479,599 B), not the ones from `KERNEL_OBJ`.
3. `fastboot flash vendor_dlkm` truncates the EROFS image by one 4 K block; pad it first.
4. Repair super with `fastboot wipe-super super_empty.img` (matching the ROM), never with
   `create-logical-partition` without a group.
5. `fastboot -w` does not format; use `mke2fs` / `make_f2fs` from recovery.

The build's own `vbmeta` describes `boot`, `vendor_boot` and `dtbo`; flashing a rebuilt
`boot`/`recovery` breaks the chain unless the matching `vbmeta` (flags=3) goes with it.
