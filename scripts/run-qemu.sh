#!/usr/bin/env bash
# Boots the newest ISO in QEMU with virtio-gpu + GL (needed for Hyprland). UEFI via OVMF.
set -euo pipefail
ISO=$(ls -t "$(dirname "$0")/../out/"*.iso | head -1)
DISK=/tmp/materialos-disk.qcow2
[ -f "$DISK" ] || qemu-img create -f qcow2 "$DISK" 30G
exec qemu-system-x86_64 -enable-kvm -m 6G -smp 4 -cpu host \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/edk2/x64/OVMF_CODE.4m.fd \
  -cdrom "$ISO" -drive file="$DISK",if=virtio \
  -device virtio-vga-gl -display gtk,gl=on \
  -audiodev pipewire,id=snd -device intel-hda -device hda-duplex,audiodev=snd \
  -nic user,model=virtio-net-pci -boot d
