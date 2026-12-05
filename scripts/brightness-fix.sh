#!/usr/bin/env bash
# NullRoot-Shell: fix screen brightness on NVIDIA laptops (ASUS TUF and others)
# where the brightness value changes but the screen stays the same.
#
# Adds acpi_backlight=native to the kernel command line so the NVIDIA driver
# makes its own backlight (nvidia_0), then rebuilds the boot image.
#   brightness-fix.sh          apply
#   brightness-fix.sh undo     remove it again
set -e
[ "$(id -u)" -eq 0 ] || exec sudo "$0" "$@"

CMDLINE=/etc/kernel/cmdline
PARAM=acpi_backlight=native

if [ ! -f "$CMDLINE" ]; then
    echo "No $CMDLINE here. Add '$PARAM' to your bootloader's kernel options by hand"
    echo "(GRUB: GRUB_CMDLINE_LINUX_DEFAULT in /etc/default/grub, then grub-mkconfig)."
    exit 1
fi

cp "$CMDLINE" "$CMDLINE.bak-nullroot-$(date +%Y%m%d-%H%M%S)"
if [ "$1" = "undo" ]; then
    sed -i "s/ *$PARAM//" "$CMDLINE"
    echo "Removed $PARAM."
else
    if grep -qw "$PARAM" "$CMDLINE"; then
        echo "$PARAM is already set."
    else
        sed -i "s/\$/ $PARAM/" "$CMDLINE"
        echo "Added $PARAM."
    fi
fi
echo "Kernel command line: $(cat "$CMDLINE")"

# Limine can pass its own cmdline, which would override the one in the image
for f in /boot/limine.conf /boot/limine/limine.conf /boot/EFI/limine/limine.conf /boot/EFI/BOOT/limine.conf; do
    if [ -f "$f" ] && grep -qiE '^\s*(kernel_)?cmdline:' "$f"; then
        echo
        echo "Note: $f has its own cmdline: line. Add $PARAM there too if brightness still doesn't work."
    fi
done

echo
echo "Rebuilding the boot image (mkinitcpio -P)…"
mkinitcpio -P
echo
echo "Done. Reboot, then brightness keys and the NullRoot slider should work."
echo "If it got worse: $0 undo   (and reboot)"
