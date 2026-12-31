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
                                (partitions then appear in Thunar and disk-mount)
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
        echo "Attached! Partitions are now visible in Thunar and disk-mount:"
        lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINT "$DEV"
        echo ""
        echo "Tip: Run 'disk-mount' or click the partition in Thunar to mount."
        echo "When finished, detach cleanly with:  vhdx-mount detach $(basename "$DEV")"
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

  diskMountTui = pkgs.writeShellScriptBin "disk-mount" ''
    set -euo pipefail

    # Ultra-light (~3 MB RAM) fzf + udisksctl TUI to mount/unmount physical & VHDX partitions
    while true; do
      LIST="$(lsblk -rpno NAME,SIZE,FSTYPE,LABEL,MOUNTPOINT | awk '$3 != "" && $3 != "swap"')"
      if [ -z "$LIST" ]; then
        echo "No mountable filesystems found."
        exit 0
      fi

      CHOICE="$(printf '%s\n' "$LIST" | ${pkgs.fzf}/bin/fzf \
        --header="Enter: mount/unmount | Esc: quit  (DEV  SIZE  FS  LABEL  MOUNTPOINT)" \
        --prompt="disk> " \
        --layout=reverse \
        --border)" || exit 0

      DEV="$(printf '%s' "$CHOICE" | awk '{print $1}')"
      MNT="$(lsblk -rno MOUNTPOINT "$DEV" | head -n1)"

      if [ -n "$MNT" ]; then
        echo "Unmounting $DEV ($MNT)..."
        udisksctl unmount -b "$DEV" || sudo umount "$DEV"
      else
        echo "Mounting $DEV..."
        udisksctl mount -b "$DEV" || true
      fi
      sleep 0.6
    done
  '';

  gpartedWrapper = pkgs.writeShellScriptBin "gparted-root" ''
    set -euo pipefail
    if command -v xhost >/dev/null 2>&1; then
      xhost +SI:localuser:root >/dev/null 2>&1 || true
    fi
    exec sudo -E ${pkgs.gparted}/bin/gparted "$@"
  '';
in
{
  home.packages = with pkgs; [
    gparted         # Visual partition & formatting manager (GTK3, 0 MB idle)
    qemu-utils      # Lightweight `qemu-nbd` + `qemu-img` for VHDX/VHD/QCOW2/VMDK
    vhdxMountScript # `vhdx-mount attach|detach|list`
    diskMountTui    # Ultra-light `disk-mount` fzf TUI (~3 MB RAM)
    gpartedWrapper  # `gparted-root` launcher for non-NixOS X11 polkit compatibility
  ];
}
