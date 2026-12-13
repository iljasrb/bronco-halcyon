#!/usr/bin/env bash
# Install the bronco port into a synced Halcyon 17.0 tree.
#
#   ./apply.sh /path/to/halcyon
#
# Idempotent: a patch that is already applied is detected by its reverse check and
# skipped, so this can be re-run after every `repo sync`.
set -euo pipefail

tree=${1:?usage: apply.sh <tree>}
here=$(cd "$(dirname "$0")" && pwd)
patches=$here/patches

bronco=$tree/device/motorola/bronco
common=$tree/device/motorola/sm8475-common

[[ -d $bronco ]] || { echo "no device tree at $bronco — sync the tree first" >&2; exit 1; }
[[ -d $common ]] || { echo "no common tree at $common — sync the tree first" >&2; exit 1; }

apply_patch() { # <repo> <patch> [extra git-apply args...]
    local repo=$1 patch=$2; shift 2
    if git -C "$repo" apply --reverse --check "$@" "$patch" 2>/dev/null; then
        echo "already applied: $(basename "$patch")"
        return 0
    fi
    git -C "$repo" apply "$@" "$patch"
    echo "applied: $(basename "$patch")"
}

echo "== product files =="
install -m644 "$here/device/halcyon_bronco.mk" "$bronco/halcyon_bronco.mk"
install -m644 "$here/device/AndroidProducts.mk" "$bronco/AndroidProducts.mk"

echo "== lineage-sdk compat (org.lineageos.platform) =="
mkdir -p "$bronco/lineage-sdk-compat"
cp -r "$here/device/lineage-sdk-compat/." "$bronco/lineage-sdk-compat/"

echo "== lineage-sdk: drop the duplicate org.lineageos.lib.phone =="
# Halcyon's Dialer vendors the module itself; two definitions abort soong.
if [ -f "$tree/lineage-sdk/lib/Android.bp" ] && [ -f "$tree/packages/apps/Dialer/lib/Android.bp" ]; then
    mv "$tree/lineage-sdk/lib/Android.bp" "$tree/lineage-sdk/lib/Android.bp.disabled"
    echo "disabled lineage-sdk/lib/Android.bp (Dialer provides the module)"
fi

echo "== lineage-sdk: build as platform modules =="
# aapt2 links org.lineageos.platform-res against the platform resources; with
# sdk_version core_platform every android:* attribute in the manifest is unresolved.
if grep -q 'sdk_version: "core_platform",' "$tree/lineage-sdk/Android.bp" 2>/dev/null; then
    python3 - "$tree/lineage-sdk/Android.bp" <<'PYEOF'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
s = p.read_text()
assert s.count('sdk_version: "core_platform",') == 2
p.write_text(s.replace('sdk_version: "core_platform",', 'platform_apis: true,'))
PYEOF
    echo "patched lineage-sdk/Android.bp (2 modules -> platform_apis: true)"
else
    echo "lineage-sdk/Android.bp already platform_apis"
fi

echo "== lineage-sdk: Android 17 API drift =="
python3 - "$tree" <<'PYEOF'
import pathlib, sys
tree = pathlib.Path(sys.argv[1])

p = tree / 'lineage-sdk/sdk/src/java/org/lineageos/internal/util/LineageLockPatternUtils.java'
s = p.read_text()
old = """public class LineageLockPatternUtils extends LockPatternUtils {
    public LineageLockPatternUtils(Context context) {
        super(context);
    }

    public boolean shouldPassToSecurityView(int userId) {
        return getBoolean(LineageSettings.Secure.LOCK_PASS_TO_SECURITY_VIEW, false, userId);
    }

    public void setPassToSecurityView(boolean enabled, int userId) {
        setBoolean(LineageSettings.Secure.LOCK_PASS_TO_SECURITY_VIEW, enabled, userId);
    }
}"""
new = """public class LineageLockPatternUtils extends LockPatternUtils {
    private final Context mContext;

    public LineageLockPatternUtils(Context context) {
        super(context);
        mContext = context;
    }

    // LockPatternUtils.getBoolean()/setBoolean() are private as of Android 17.
    public boolean shouldPassToSecurityView(int userId) {
        return LineageSettings.Secure.getIntForUser(mContext.getContentResolver(),
                LineageSettings.Secure.LOCK_PASS_TO_SECURITY_VIEW, 0, userId) != 0;
    }

    public void setPassToSecurityView(boolean enabled, int userId) {
        LineageSettings.Secure.putIntForUser(mContext.getContentResolver(),
                LineageSettings.Secure.LOCK_PASS_TO_SECURITY_VIEW, enabled ? 1 : 0, userId);
    }
}"""
if old in s:
    p.write_text(s.replace(old, new))
    print('LineageLockPatternUtils: use the LineageSettings int API')

p = tree / 'lineage-sdk/sdk/src/java/lineageos/profiles/LockSettings.java'
s = p.read_text()
old = "        if (devicePolicyManager != null && devicePolicyManager.requireSecureKeyguard()) {"
new = """        // requireSecureKeyguard() was removed in Android 17; a device owner that
        // requires a password shows up as a password quality.
        if (devicePolicyManager != null && devicePolicyManager.getPasswordQuality(null)
                > DevicePolicyManager.PASSWORD_QUALITY_UNSPECIFIED) {"""
if old in s:
    p.write_text(s.replace(old, new))
    print('LockSettings: password quality instead of requireSecureKeyguard')
PYEOF

echo "== frameworks/base: make services.impl visible to lineage-sdk =="
if [ -f "$tree/frameworks/base/services/Android.bp" ]; then
    python3 - "$tree/frameworks/base/services/Android.bp" <<'PYEOF'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
s = p.read_text()
if '"//lineage-sdk"' not in s:
    i = s.index('name: "services.impl"')
    j = s.index("visibility: [", i)
    k = s.index("\n", j) + 1
    p.write_text(s[:k] + '        "//lineage-sdk",\n' + s[k:])
    print('added //lineage-sdk to services.impl visibility')
else:
    print('services.impl already visible to lineage-sdk')
PYEOF
fi

echo "== git-lfs: materialise the firmware blobs =="
# TheMuppets stores vendor/motorola/bronco/radio/*.img as LFS pointers; without
# this the build dies with "abl.img SHA1 mismatch".
while IFS= read -r attrs; do
    d=$(dirname "$attrs")
    git -C "$d" lfs install --local >/dev/null 2>&1 || true
    git -C "$d" lfs pull >/dev/null 2>&1 && echo "pulled LFS objects in $d" \
        || { echo "git lfs pull failed in $d" >&2; exit 1; }
done < <(cd "$tree" && grep -rl "filter=lfs" --include=".gitattributes" . 2>/dev/null \
    | grep -v "^./out" | sed "s|^./|$tree/|")

echo "== motocamera prebuilts =="
if [[ -d $bronco/motocamera ]]; then
    echo "already present: $bronco/motocamera"
else
    tar -C "$bronco" -xf "${MOTOCAMERA_TARBALL:?set MOTOCAMERA_TARBALL to motocamera.tar.zst}"
    echo "restored from $MOTOCAMERA_TARBALL"
fi

echo "== kernel patches (dt2w / HBM / panel) =="
apply_patch "$tree/kernel/motorola/sm8475"         "$patches/kernel-sm8475.patch"
apply_patch "$tree/kernel/motorola/sm8475-modules" "$patches/kernel-sm8475-modules.patch"

echo "== sm8475-common (USB-C role, sepolicy, dt2w flag) =="
# The patch points the reserved-size include at vendor/infinity; retarget it inside
# the patch so the applied tree still matches the patch on the next run.
tmpd=$(mktemp -d)
trap 'rm -rf "$tmpd"' EXIT
sed "s|vendor/infinity/config/BoardConfigReservedSize.mk|vendor/halcyon/config/BoardConfigReservedSize.mk|" \
    "$patches/device-sm8475-common.patch" > "$tmpd/device-sm8475-common.patch"
apply_patch "$common" "$tmpd/device-sm8475-common.patch"

echo "== frameworks/av: Codec2 store robustness =="
# bronco's IComponentStore/default2 (the Qualcomm audio HAL) has no IConfigurable;
# Halcyon's client CHECKs on that and SIGABRTs at media init.
apply_patch "$tree/frameworks/av" "$patches/frameworks-av-codec2.patch"

echo "== device fixes (overlays + VINTF flag only) =="
# The product-file hunks are Infinity-specific; the overlay and device.mk hunks are not.
apply_patch "$bronco" "$patches/device-bronco.patch" \
    --exclude=AndroidProducts.mk --exclude='*lineage_bronco.mk' --exclude='*infinity_bronco.mk' \
    --exclude=product.prop

echo
echo "done. next:"
echo "  . build/envsetup.sh && lunch halcyon_bronco-cp2a-userdebug && mka carthage"
