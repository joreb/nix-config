{
  pkgs,
  ...
}:
{
  # Reproducible user packages managed by Nix.
  # Prefer Nix here for pinned, reproducible CLI/dev tools; use brew/Brewfile for
  # third-party taps or packages not packaged (or lagging) in nixpkgs.
  home.packages = with pkgs; [
    # Core CLI utilities
    ripgrep
    fd
    jq
    yq-go
    tree
    curl
    wget
    unzip
    zip
    p7zip
    rsync
    file
    which
    gnupg
    keepassxc # Password vault + OS Secret Service (org.freedesktop.secrets)
    libsecret # `secret-tool` CLI for verifying/querying the OS keyring

    # System & process monitoring
    btop
    htop
    fastfetch
    bluetui # Lightweight Rust TUI for BlueZ Bluetooth management (0 MB idle)

    # Developer, Git & Language Toolchains
    lazygit
    rustup
    uv
    python3
    gcc # Linker needed by rustup/cargo builds
    pkg-config
    gnumake
    just
    shellcheck
    shfmt

    # Nix formatting & linting
    nixfmt
    statix
    deadnix
  ];
}
