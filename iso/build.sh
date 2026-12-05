#!/usr/bin/env bash
# Builds the MaterialOS ISO. Run with sudo on an up-to-date Arch host that has: archiso git base-devel python
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK=/var/tmp/materialos-build
PROFILE=$WORK/profile
REPO=$WORK/localrepo
BUILD_USER=${SUDO_USER:?run with sudo from a normal user}

rm -rf "$WORK"; mkdir -p "$REPO"
cp -r /usr/share/archiso/configs/releng "$PROFILE"

# 1. AUR packages -> local pacman repo (built as the invoking user, never root)
AURBUILD=$(sudo -u "$BUILD_USER" mktemp -d)
for pkg in $(grep -v '^\s*#' "$ROOT/packages/aur.txt"); do
  echo ":: building $pkg"
  sudo -u "$BUILD_USER" bash -c "cd '$AURBUILD' && git clone -q --depth 1 https://aur.archlinux.org/$pkg.git"
  # trust the signing keys the package itself lists (validpgpkeys), so signed sources verify
  for k in $(sed -n 's/^\s*validpgpkeys = //p' "$AURBUILD/$pkg/.SRCINFO"); do
    sudo -u "$BUILD_USER" gpg --batch --keyserver hkps://keyserver.ubuntu.com --recv-keys "$k" ||
    sudo -u "$BUILD_USER" gpg --batch --keyserver hkps://keys.openpgp.org --recv-keys "$k"
  done
  sudo -u "$BUILD_USER" bash -c "cd '$AURBUILD/$pkg' && makepkg -s --noconfirm --needed"
  find "$AURBUILD/$pkg" -maxdepth 1 -name "*.pkg.tar.zst" ! -name "*-debug-*" -exec cp {} "$REPO/" \;
done
repo-add -q "$REPO/materialos.db.tar.gz" "$REPO"/*.pkg.tar.zst
cat >> "$PROFILE/pacman.conf" <<CONF

[materialos]
SigLevel = Optional TrustAll
Server = file://$REPO
CONF

# 2. package list (AUR names map to the pkgname they build)
grep -v '^\s*#' "$ROOT/packages/repo.txt" >> "$PROFILE/packages.x86_64"
for f in "$REPO"/*.pkg.tar.zst; do pacman -Qp "$f" | cut -d' ' -f1; done >> "$PROFILE/packages.x86_64"
sort -u -o "$PROFILE/packages.x86_64" "$PROFILE/packages.x86_64"
# releng ships the console-only VirtualBox tools; the desktop needs the full ones (they conflict)
sed -i '/^virtualbox-guest-utils-nox$/d' "$PROFILE/packages.x86_64"

# 3. overlay, plymouth assets, branding
cp -a "$ROOT/airootfs/." "$PROFILE/airootfs/"
python3 "$ROOT/scripts/gen-plymouth-assets.py" "$PROFILE/airootfs/usr/share/plymouth/themes/materialos"
BG="$PROFILE/airootfs/usr/share/backgrounds/materialos"
# no wallpapers of your own? render the built-in ones
[ -n "$(ls "$BG/"*.{jpg,png} 2>/dev/null)" ] || python3 "$ROOT/scripts/gen-wallpapers.py" "$BG"
sed -i 's/^iso_name=.*/iso_name="materialos"/; s/^iso_label=.*/iso_label="MATERIALOS_$(date +%Y%m)"/;
        s/^iso_publisher=.*/iso_publisher="MaterialOS"/; s/^iso_application=.*/iso_application="MaterialOS Live"/' "$PROFILE/profiledef.sh"
cat >> "$PROFILE/profiledef.sh" <<'PERMS'
file_permissions+=(
  ["/usr/local/bin/materialos-theme"]="0:0:755"
  ["/usr/local/bin/materialos-settings"]="0:0:755"
  ["/usr/local/bin/materialos-setup-live"]="0:0:755"
  ["/usr/local/bin/materialos-create-user"]="0:0:755"
  ["/usr/local/bin/materialos-ai"]="0:0:755"
  ["/usr/local/bin/materialos-update"]="0:0:755"
  ["/usr/local/bin/materialos-lockstyle"]="0:0:755"
  ["/usr/local/bin/materialos-hyprfmt"]="0:0:755"
  ["/usr/local/bin/materialos-glance"]="0:0:755"
  ["/usr/local/bin/materialos-lock"]="0:0:755"
  ["/usr/local/bin/materialos-welcome"]="0:0:755"
  ["/usr/local/bin/materialos-drivers"]="0:0:755"
  ["/usr/local/bin/materialos-hyprland"]="0:0:755"
  ["/usr/local/bin/materialos-hypr-exit"]="0:0:755"
  ["/usr/local/bin/materialos-installer"]="0:0:755"
  ["/usr/local/bin/materialos-install-backend"]="0:0:755"
  ["/etc/skel/.local/share/dark-mode.d/materialos.sh"]="0:0:755"
  ["/etc/skel/.local/share/light-mode.d/materialos.sh"]="0:0:755"
)
PERMS
cat > "$PROFILE/airootfs/etc/os-release" <<'OSR'
NAME="MaterialOS"
PRETTY_NAME="MaterialOS (Arch Linux based)"
ID=materialos
ID_LIKE=arch
BUILD_ID=rolling
ANSI_COLOR="38;2;208;188;255"
HOME_URL="https://archlinux.org/"
LOGO=materialos
OSR

# 4. boot splash: plymouth hook in the live initramfs + quiet splash on every boot entry
sed -i 's/\(HOOKS=([^)]*\)kms/\1kms plymouth/' "$PROFILE/airootfs/etc/mkinitcpio.conf.d/archiso.conf"
find "$PROFILE/efiboot" "$PROFILE/grub" "$PROFILE/syslinux" -type f \( -name '*.conf' -o -name '*.cfg' \) \
  -exec sed -i '/archisobasedir/ s/$/ quiet splash loglevel=3 rd.udev.log_level=3 vt.global_cursor_default=0/' {} +
find "$PROFILE/efiboot" "$PROFILE/grub" "$PROFILE/syslinux" -type f -exec sed -i 's/Arch Linux install medium/MaterialOS live/g' {} +

# 5. services
W="$PROFILE/airootfs/etc/systemd/system"
mkdir -p "$W/multi-user.target.wants"
ln -sf /usr/lib/systemd/system/NetworkManager.service "$W/multi-user.target.wants/"
ln -sf /usr/lib/systemd/system/bluetooth.service      "$W/multi-user.target.wants/"
ln -sf /etc/systemd/system/materialos-setup-live.service "$W/multi-user.target.wants/"
ln -sf /etc/systemd/system/materialos-flathub.service "$W/multi-user.target.wants/"
ln -sf /etc/systemd/system/materialos-drivers.service "$W/multi-user.target.wants/"
for s in cups power-profiles-daemon fwupd-refresh.timer; do ln -sf /usr/lib/systemd/system/$s* "$W/multi-user.target.wants/" 2>/dev/null; done
mkdir -p "$PROFILE/airootfs/etc/systemd/user/timers.target.wants"
ln -sf /etc/systemd/user/materialos-update-check.timer "$PROFILE/airootfs/etc/systemd/user/timers.target.wants/"
# version this ISO ships; updates compare against it
echo "${MATERIALOS_VERSION:-$(cat "$ROOT/VERSION")}" > "$PROFILE/airootfs/etc/materialos/version"
ln -sf /usr/lib/systemd/system/greetd.service         "$W/display-manager.service"
rm -f "$W/getty@tty1.service.d/autologin.conf"   # releng autologins root on tty1; greetd owns vt1 now

mkarchiso -v -w "$WORK/work" -o "$ROOT/out" "$PROFILE"
chown -R "$BUILD_USER" "$ROOT/out"
echo "ISO written to $ROOT/out/"
