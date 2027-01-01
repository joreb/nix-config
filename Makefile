ARCH := $(shell uname -m)
SYSTEM := $(if $(filter x86_64 amd64,$(ARCH)),x86_64-linux,aarch64-linux)
PROFILE ?= $(USER)@$(SYSTEM)
BREW ?= $(shell command -v brew 2>/dev/null || echo /home/linuxbrew/.linuxbrew/bin/brew)

.PHONY: help bootstrap switch hm update upgrade-all brew-sync brew-clean brew-dump flatpak-dump flatpak-update agy-install ollama-install tailscale-install blood-install narayam-up paperclip-up openbox-session check fmt gc

help:
	@echo "Targets:"
	@echo "  make bootstrap          Install Nix + Homebrew (if missing) and apply full config"
	@echo "  make switch             Apply Home Manager flake and sync brew/Brewfile"
	@echo "  make hm                 Apply Home Manager flake only"
	@echo "  make update             Update flake.lock + Homebrew, then switch"
	@echo "  make upgrade-all        Update Nix flake, Homebrew, Flatpaks, rustup, agy, and Ollama"
	@echo "  make brew-sync          Install packages declared in brew/Brewfile"
	@echo "  make brew-clean         Sync brew/Brewfile and remove unlisted Homebrew packages"
	@echo "  make brew-dump          Export currently installed Homebrew packages to brew/Brewfile"
	@echo "  make flatpak-dump       Print installed Flatpak app IDs ready to paste into home/apps.nix"
	@echo "  make flatpak-update     Update installed Flatpak applications"
	@echo "  make agy-install        Install/update Google Antigravity CLI (agy)"
	@echo "  make ollama-install     Install/update Ollama via official prebuilt GPU installer"
	@echo "  make tailscale-install  Install/enable Tailscale daemon (tailscaled) and set user operator"
	@echo "  make blood-install      Install/update Blood compiler toolchain (~/.blood/bin)"
	@echo "  make narayam-up         Install deps, onboard (if first run), and start joreb/narayam-config"
	@echo "  make openbox-session    Register 'Openbox (KDE-Light / Nix)' in /usr/share/xsessions"
	@echo "  make check              Validate Nix flake and Homebrew bundle"
	@echo "  make fmt                Format Nix files with nixfmt"
	@echo "  make gc                 Clean old Nix generations and Homebrew cache"

bootstrap:
	./scripts/bootstrap.sh --profile "$(PROFILE)"

switch:
	./scripts/sync.sh --profile "$(PROFILE)"

hm:
	./scripts/sync.sh --profile "$(PROFILE)" --skip-brew

update:
	./scripts/sync.sh --profile "$(PROFILE)" --update

upgrade-all: update
	@if command -v flatpak >/dev/null 2>&1; then \
		echo ""; echo "==> Updating Flatpak apps..."; \
		flatpak update -y; \
	fi
	@if command -v rustup >/dev/null 2>&1; then \
		echo ""; echo "==> Updating rustup toolchains..."; \
		rustup update; \
	fi
	@echo ""; echo "==> Updating Google Antigravity CLI (agy)..."
	@curl -fsSL https://antigravity.google/cli/install.sh | bash
	@echo ""; echo "==> Updating Ollama (official prebuilt installer)..."
	@curl -fsSL https://ollama.com/install.sh | sh
	@echo ""
	@echo "All user layers updated! Run 'sudo pacman -Syu' for host OS/kernel updates, and commit flake.lock when happy."

brew-sync:
	$(BREW) bundle --file=brew/Brewfile --no-upgrade

brew-clean:
	$(BREW) bundle --file=brew/Brewfile --cleanup

brew-dump:
	$(BREW) bundle dump --file=brew/Brewfile --force --describe

flatpak-dump:
	@if command -v flatpak >/dev/null 2>&1; then \
		echo "# Paste desired app IDs into home/apps.nix -> services.flatpak.packages:"; \
		flatpak list --app --columns=application | sort -u | sed 's/^/  "/; s/$$/"/'; \
	else \
		echo "flatpak is not installed."; \
	fi

flatpak-update:
	flatpak update -y

agy-install:
	curl -fsSL https://antigravity.google/cli/install.sh | bash

ollama-install:
	curl -fsSL https://ollama.com/install.sh | sh

tailscale-install:
	curl -fsSL https://tailscale.com/install.sh | sh
	sudo systemctl enable --now tailscaled
	sudo tailscale set --operator="$$USER"

blood-install:
	curl -fsSL https://blood-lang.org/install.sh | sh

narayam-up:
	narayam-up

paperclip-up: narayam-up

openbox-session:
	./scripts/install-openbox-session.sh

check:
	nix flake check
	@if [ -x "$(BREW)" ]; then $(BREW) bundle check --file=brew/Brewfile || true; fi

fmt:
	nix fmt

gc:
	nix-collect-garbage --delete-older-than 14d
	@if [ -x "$(BREW)" ]; then $(BREW) cleanup --prune=14; fi
