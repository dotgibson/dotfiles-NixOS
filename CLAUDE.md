# CLAUDE.md — dotfiles-NixOS

Project memory for Claude Code, auto-loaded every session. The rules every dotgibson
repo shares (the system and its layers, `core/` being read-only, the `make` vocabulary,
no tooling attribution, commit conventions) are vendored from Core and pulled in here:

@core/CLAUDE.fleet.md

This file says only what is true of this repo. For the Core rules that are not fleet-wide
(the load order, the manifest contract) see dotfiles-core's
[`README.md`](https://github.com/dotgibson/dotfiles-core/blob/main/README.md) and
[`CONTRIBUTING.md`](https://github.com/dotgibson/dotfiles-core/blob/main/CONTRIBUTING.md).

## What this repo is

`dotfiles-NixOS` is the **OS-native layer for NixOS**. It vendors Core under `core/` and,
unlike every other machine repo, has a **second owner** of `$HOME`: `nix/`.

## The rule that bites

The boundary between `nix/` and `bootstrap.sh` is exact, and `README.md` ("The boundary")
has the measured reason:

- `nix/` (`nixos.nix`, `home.nix`) owns packages, `PATH`, tpm, the login-shell
  **declaration** and nix-ld.
- `bootstrap.sh` owns **every link** and the zsh entry (`~/.zshrc`, `$ZDOTDIR/.zshrc`).

So `home.nix` declares **no `home.file`, no `programs.zsh`**, and exactly one
`xdg.configFile` (tpm). Adding one for anything the driver links makes the driver silently
relink it and then home-manager refuse to activate at all. tpm is the one safe exception,
because Core presence-guards it rather than linking it.

## Where things are

- `nix/` — `nixos.nix` + `home.nix`, and `nix/README.md` for the mechanism
- `os/nixos.zsh`, `os/nixos.capabilities` — the OS overlay and capability declaration
- `bootstrap.sh` — symlinks Core + OS files into place
- `test/` — the repo's own suite
- `core/` — vendored Core (read-only here; edit upstream in dotfiles-core)
