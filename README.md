# Roudix-caches

[Cachix](https://cachix.org) binary cache for [Roudix](https://github.com/RoudineBWT/Roudix), Roudine's custom NixOS distribution.

## What's in this repo

This repo contains a Nix flake (`flake.nix` / `flake.lock`) and package definitions (`pkgs/`) built specifically for Roudix — only packages that differ from nixpkgs (newer version, custom patch, different packaging). Anything identical to nixpkgs (Heroic, PrismLauncher, Lutris…) is taken straight from nixpkgs and `cache.nixos.org`. Currently it packages:

- **Faugus** — game launcher (with `lsfg-vk` / `umu-run` path integration)
- **OpenLinkHub** — Corsair peripherals control (upstream binary release)
- **epic-games-launcher** — official native Epic Games Launcher (Preview), from Epic's AppImage wrapped with `appimageTools.wrapType2` (python3 + gnutls for GE-Proton). Its self-updater is disabled (read-only store) and `pkgs/epic-games-launcher/source.json` is bumped automatically every 3 hours by `update-epic-games-launcher.yml`
- **openbnet** — [OpenBattlenet](https://github.com/GloriousEggroll/openbnet), open-source Battle.net launcher, built from upstream's flake at its latest release tag (without the in-app shop pages). `update-openbnet.yml` bumps the tag daily
- **scxctl.nix** — sched-ext (scx) scheduler control tool, built with a recent stable rustc
- **scx** — scheduler suite taken from `nixpkgs` `staging-next`

A GitHub Actions workflow (`.github/workflows`) builds these packages in CI and automatically pushes them to the `roudix.cachix.org` cache, so you don't have to compile everything locally.

## Enabling the cache on NixOS

The cache is identified by:

- URL: `https://roudix.cachix.org`
- Public key: `roudix.cachix.org-1:h5EnhsXw4Mr6pLUpZIalE8SlfH1kKXgvPFvl+yrTAaQ=`

### Option 1 — via `configuration.nix` (or a NixOS module in your flake)

Add these lines to your system configuration:

```nix
nix.settings = {
  substituters = [ "https://roudix.cachix.org" ];
  trusted-public-keys = [ "roudix.cachix.org-1:h5EnhsXw4Mr6pLUpZIalE8SlfH1kKXgvPFvl+yrTAaQ=" ];
};
```

Then rebuild your system:

```bash
sudo nixos-rebuild switch
```

### Option 2 — via `nixConfig` in a flake

If you're consuming this cache from another flake, you can declare it directly there:

```nix
nixConfig = {
  extra-substituters = [ "https://roudix.cachix.org" ];
  extra-trusted-public-keys = [ "roudix.cachix.org-1:h5EnhsXw4Mr6pLUpZIalE8SlfH1kKXgvPFvl+yrTAaQ=" ];
};
```

Nix will prompt you to trust this source on first evaluation (unless `accept-flake-config = true` is already set).

### Option 3 — via the `cachix` CLI

```bash
nix-env -iA nixpkgs.cachix
cachix use roudix
```

## Installing the packages

The flake exposes `scxctl`, `scx`, `faugus`, `openlinkhub`, `epic-games-launcher` and `openbnet` as `roudix-caches.packages.<system>.<name>`. `scxctl` is how it's consumed in Roudix's own `flake.nix` for the scheduler switcher; the others can either be taken from the flake outputs or pulled in with `callPackage` from the `pkgs/` folder.

### 1. Add it as a flake input

```nix
inputs.roudix-caches = {
  url = "github:RoudineBWT/Roudix-caches";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

### 2. Reference the `pkgs/` folder and `callPackage` what you need

This can live in any module you import — a Home Manager module, a NixOS module, wherever fits your config (it doesn't have to be a file called `gaming-home.nix`, that's just how it's organized in Roudix):

```nix
{ pkgs, inputs, ... }:
let
  roudixPkgs = inputs.roudix-caches + "/pkgs";
in
{
  home.packages = with pkgs; [
    (callPackage "${roudixPkgs}/faugus" {})
  ];
}
```

Use `home.packages` in a Home Manager module, or `environment.systemPackages` in a NixOS module — either works, `callPackage` doesn't care.

### 3. Rebuild

```bash
sudo nixos-rebuild switch
```

(or `home-manager switch`, depending on where you added the package)

## Verifying it works

Once the cache is enabled, running `nixos-rebuild switch` (or any build that pulls one of the packages above) should show a download from `roudix.cachix.org` instead of a local build.
