git clone https://github.com/raphael-resources/android_device_xiaomi_sm8150-common.git device/xiaomi/sm8150-common
git clone https://github.com/raphael-resources/android_kernel_xiaomi_sm8150.git kernel/xiaomi/sm8150
git clone https://github.com/raphael-resources/android_hardware_xiaomi.git hardware/xiaomi
git clone https://github.com/Lunaris-AOSP/vendor_lunaris-priv_keys.git vendor/lunaris-priv/keys
git clone https://github.com/raphael-resources/device_xiaomi_miuicamera.git -b 16.2 device/xiaomi/miuicamera
git clone https://github.com/AxionAOSP/android_packages_apps_ViPER4AndroidFX.git -b v4a packages/apps/ViPER4AndroidFX

# Apply the patches in patches/<repo path>/ to the matching source repos.
# Runs in a subshell so nothing leaks into the build environment.
apply_raphael_patches() (
    patches_dir="$PWD/device/xiaomi/raphael/patches"

    find "$patches_dir" -type f -name "*.patch" | LC_ALL=C sort | while IFS= read -r patch; do
        repo="${patch#"$patches_dir"/}"
        name="${repo##*/}"
        repo="${repo%/*}"

        if [ ! -e "$repo/.git" ]; then
            echo "$repo: repository not found, skipping $name"
            continue
        fi

        # Skip if the change is already in the tree or was committed before
        subject="$(git mailinfo /dev/null /dev/null < "$patch" | sed -n 's/^Subject: //p')"
        if git -C "$repo" apply --reverse --check "$patch" 2>/dev/null ||
                git -C "$repo" log -n 200 --format=%s | grep -Fxq -- "$subject"; then
            echo "$repo: already applied, skipping $name"
            continue
        fi

        echo "$repo: applying $name"
        if ! git -C "$repo" am -3 "$patch" < /dev/null; then
            echo "$repo: FAILED to apply $name"
            git -C "$repo" am --abort 2>/dev/null
        fi
    done
)

echo ""
if [ -c /dev/tty ]; then
    read -p "Building for raphael?: (y/n) [default: n]: " choice < /dev/tty
else
    read -p "Building for raphael?: (y/n) [default: n]: " choice
fi

case "$choice" in
    [yY]*|1)
        echo "Removing existing Dolby..."
        rm -rf packages/apps/LunarisDolby
        echo "Cloning raphael repos for Dolby..."
        git clone https://github.com/oscaro-resources/hardware_dolby.git -b lunaris-dolby hardware/dolby
	git clone https://github.com/raphael-resources/proprietary_vendor_xiaomi_raphael.git vendor/xiaomi/raphael
	git clone https://github.com/raphael-resources/proprietary_vendor_xiaomi_sm8150-common.git vendor/xiaomi/sm8150-common
	git clone https://github.com/raphael-resources/vendor_xiaomi_miuicamera.git -b 17.0 vendor/xiaomi/miuicamera
        echo "Applying raphael source patches..."
        apply_raphael_patches
        ;;
    *)
        echo "Skipping raphael repos and patches."
        ;;
esac

unset -f apply_raphael_patches
