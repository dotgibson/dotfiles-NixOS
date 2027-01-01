# nix/nixos.nix — the SYSTEM-side fragment of dotfiles-NixOS.
#
# DELIBERATELY NOT NAMED configuration.nix. A file with that name invites being copied
# over yours, and yours carries the things only your machine knows: the
# hardware-configuration.nix import, the bootloader, the filesystems,
# system.stateVersion. This is a plain importable module instead — add it to your imports
# and keep your own configuration:
#
#     # /etc/nixos/configuration.nix
#     { pkgs, ... }:
#     {
#       imports = [
#         ./hardware-configuration.nix
#         /home/you/dotfiles-NixOS/nix/nixos.nix
#       ];
#       users.users.you.shell = pkgs.zsh;
#     }
#
#     $ sudo nixos-rebuild switch
#
# NEVER EDIT THIS FILE ON A MACHINE. The daily update (`maint-install --auto`) skips a
# checkout with edited files, so one local change here stops every new release. Anything
# only your machine knows, your username included, goes in /etc/nixos.
#
# WHY THERE IS A SYSTEM HALF AT ALL. Almost everything this repo needs is per-user and
# belongs in nix/home.nix. Three things cannot be:
#   · programs.zsh.enable — this is what puts zsh in /etc/shells, and a shell that is not
#     in /etc/shells is not a shell a login can be set to.
#   · users.users.<name>.shell — the login-shell declaration itself. It names you, so it
#     goes in YOUR configuration (above), not here. bootstrap.sh PRINTS it rather than
#     running chsh; see its bootstrap_closing().
#   · programs.nix-ld.enable — the dynamic loader prebuilt binaries (mise's runtimes, the
#     Claude Code remote CLI) need. The loader at /lib64 is system state; see below.
#
# The boundary is in nix/README.md. Short version: nix/ owns packages, PATH, tpm, nix-ld
# and the login shell; bootstrap.sh owns every link and the zsh entry.
{ config, pkgs, lib, ... }:

{
  # ── the login shell, half one: make zsh a valid one ─────────────────────────
  # Installs zsh system-wide and adds it to /etc/shells. Live, because it is safe on any
  # box and is the half that has no per-user alternative.
  programs.zsh.enable = true;

  # ── the login shell, half two: declare it ───────────────────────────────────
  # NOT HERE: `users.users.<you>.shell = pkgs.zsh;` goes in /etc/nixos/configuration.nix
  # (see the top of this file). Declaring it is what makes the choice survive a rebuild —
  # `chsh` takes on NixOS (users.mutableUsers defaults to true) and is exactly the state a
  # rebuild does not reproduce.

  # ── the minimum needed BEFORE home-manager runs ─────────────────────────────
  # Everything else belongs in nix/home.nix. These two are here because you need them to
  # clone this repo and run ./bootstrap.sh in the first place, which is the step that
  # wires the config home-manager's package set then fills in.
  environment.systemPackages = with pkgs; [ git zsh ];

  # ── unfree: exactly one package ─────────────────────────────────────────────
  # nix/home.nix installs `op` (_1password-cli), which is unfree. With home-manager as a
  # NixOS module and useGlobalPkgs = true, THIS nixpkgs config governs home.packages too.
  # It is a predicate rather than allowUnfree = true so nothing else slips in. Don't want
  # `op`? Delete this and its line in home.nix together.
  nixpkgs.config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) [ "1password-cli" ];

  # ── foreign binaries: nix-ld ────────────────────────────────────────────────
  # NixOS ships stub-ld at /lib64/ld-linux-x86-64.so.2, which refuses every prebuilt,
  # dynamically-linked binary. mise's runtimes, the Claude Code remote CLI and anything
  # else downloaded rather than built by Nix are exactly that. nix-ld replaces the stub
  # with a shim that resolves them against a Nix-provided library set. Live, because the
  # bootstrap depends on it and it is a system option with no per-user alternative.
  programs.nix-ld.enable = true;
  # The module's default library set covers the common cases (libstdc++, zlib, openssl,
  # curl, …). If a tool still reports a missing .so, ADD to it here:
  # programs.nix-ld.libraries = with pkgs; [ … ];

  # mise compiles every runtime from source on NixOS unless told not to, because without
  # nix-ld a prebuilt one cannot start. With nix-ld it can, and the source build fails here
  # (Node's configure wants a python this layer does not install). Keep the two together.
  environment.sessionVariables.MISE_ALL_COMPILE = "0";

  # ── deliberately commented: the auto-upgrade ────────────────────────────────
  # This is why os/nixos.capabilities declares NO MAINT_UNATTENDED_UPGRADE. NixOS has a
  # first-class unattended upgrader and Core's maint runner must not run a second one
  # beside it — two upgraders racing on one box is worse than none. If you want
  # unattended upgrades, turn THIS on and leave the capability key absent.
  # system.autoUpgrade.enable = true;
  # system.autoUpgrade.allowReboot = false;

  # ── deliberately commented: flakes ──────────────────────────────────────────
  # os/nixos.capabilities' PKG_SEARCH carries `--extra-experimental-features nix-command`
  # precisely so this is NOT required — the declaration has to be true on a box that
  # never enabled it. Turn it on if you want it; nothing here depends on it.
  # nix.settings.experimental-features = [ "nix-command" "flakes" ];
}
