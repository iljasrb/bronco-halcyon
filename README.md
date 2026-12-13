# bronco — Halcyon 17.0 (Calla Lily)

Port of the Motorola ThinkPhone (`bronco`, sm8475/waipio) to Halcyon 17.0, built on the
LineageOS 24.0 device stack.

```
bronco.xml   repo local manifest: device stack, blobs, lineage-sdk
device/      halcyon_bronco product + Lineage SDK compatibility for the device tree
patches/     one patch per repo, applied by apply.sh after every repo sync
apply.sh     installs the port into a synced tree
NOTES.md     what is ported, what is not, and the flash checklist
```

```bash
repo init -u https://github.com/halcyonproject/manifest -b 17.0 --git-lfs
cp bronco.xml .repo/local_manifests/
repo sync -c --no-clone-bundle --no-tags --optimized-fetch --prune -j4
./apply.sh /path/to/tree
. build/envsetup.sh && lunch halcyon_bronco-cp2a-userdebug && mka carthage
```
