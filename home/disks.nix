{
  pkgs,
  ...
}:
let
  vhdxMountScript = pkgs.writeShellScriptBin "vhdx-mount" ''
    set -euo pipefail

    QEMU_NBD="${pkgs.qemu-utils}/bin/qemu-nbd"

    usage() {
      cat <<EOF
Usage: vhdx-mount <command> [args]

Commands:
  attach <image> [--readonly]   Attach a .vhdx/.vhd/.qcow2/.vmdk/.vdi image via /dev/nbdX
                                (partitions then appear in Thunar and GNOME Disks)
  detach [nbd0 | all]           Unmount partitions and detach NBD device (default: all)
  list                          Show currently attached NBD virtual disks & partitions
EOF
    }

    find_free_nbd() {
      for dev in /dev/nbd[0-9] /dev/nbd[0-9][0-9]; do
        [ -b "$dev" ] || continue
        local size_file="/sys/class/block/$(basename "$dev")/size"
        if [ -r "$size_file" ] && [ "$(cat "$size_file")" = "0" ]; then
          echo "$dev"
          return 0
        fi
      done
      return 1
    }

    detach_one() {
      local dev="$1"
      [[ "$dev" == /dev/* ]] || dev="/dev/$dev"
      [ -b "$dev" ] || return 0

      # Unmount any mounted partitions on this NBD device first
      for part in "''${dev}"p*; do
        [ -b "$part" ] || continue
        if findmnt -rn "$part" >/dev/null 2>&1; then
          echo "Unmounting $part..."
          udisksctl unmount -b "$part" 2>/dev/null || sudo umount "$part"
        fi
      done

      echo "Detaching $dev..."
      sudo "$QEMU_NBD" -d "$dev"
    }

    case "''${1:-}" in
      attach)
        if [ $# -lt 2 ]; then
          usage >&2
          exit 1
        fi
        IMAGE="$(realpath "$2")"
        shift 2
        EXTRA_ARGS=()
        if [ "''${1:-}" = "--readonly" ] || [ "''${1:-}" = "-r" ]; then
          EXTRA_ARGS+=(--read-only)
        fi

        if [ ! -f "$IMAGE" ]; then
          echo "Error: file not found: $IMAGE" >&2
          exit 1
        fi

        if [ ! -b /dev/nbd0 ]; then
          echo "Loading nbd kernel module..."
          sudo modprobe nbd max_part=16
          sleep 0.3
        fi

        DEV="$(find_free_nbd)" || {
          echo "Error: no free /dev/nbd* device found. Run 'vhdx-mount detach all'." >&2
          exit 1
        }

        echo "Attaching $IMAGE -> $DEV..."
        sudo "$QEMU_NBD" "''${EXTRA_ARGS[@]}" -c "$DEV" "$IMAGE"
        sudo udevadm settle 2>/dev/null || sleep 1

        echo ""
        echo "Attached! Partitions are now visible in Thunar and GNOME Disks:"
        lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINT "$DEV"
        echo ""
        echo "Tip: Click the partition in Thunar/Disks to mount, or run:"
        echo "     udisksctl mount -b ''${DEV}p1"
        echo "When finished, detach cleanly with:"
        echo "     vhdx-mount detach $(basename "$DEV")"
        ;;

      detach)
        TARGET="''${2:-all}"
        if [ "$TARGET" = "all" ]; then
          found=false
          for dev in /dev/nbd[0-9] /dev/nbd[0-9][0-9]; do
            [ -b "$dev" ] || continue
            size_file="/sys/class/block/$(basename "$dev")/size"
            if [ -r "$size_file" ] && [ "$(cat "$size_file")" != "0" ]; then
              detach_one "$dev"
              found=true
            fi
          done
          if [ "$found" = false ]; then
            echo "No attached NBD virtual disks."
          fi
        else
          detach_one "$TARGET"
        fi
        ;;

      list)
        if ls /dev/nbd* >/dev/null 2>&1; then
          lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINT /dev/nbd[0-9] 2>/dev/null || true
        else
          echo "nbd module not loaded (no virtual disks attached)."
        fi
        ;;

      *)
        usage >&2
        exit 1
        ;;
    esac
  '';
in
{
  home.packages = with pkgs; [
    gnome-disk-utility # GUI disk & ISO/IMG manager (`gnome-disks`)
    qemu-utils         # Lightweight `qemu-nbd` + `qemu-img` for VHDX/VHD/QCOW2/VMDK
    vhdxMountScript    # One-command `vhdx-mount attach|detach|list` wrapper
  ];
}
