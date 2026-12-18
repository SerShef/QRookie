# QRookie

Download and install Quest games from ROOKIE Public Mirror (like [VRP Rookie Sideloader](https://github.com/VRPirates/rookie) but for Linux and macOS).

This is the maintained fixed fork. It swaps broken mirrors that broke game listing with working ones. AUR, self-hosted Flatpak, Nix, and macOS Apple Silicon/Intel DMGs are available.

## Fork fixes

- Creates `~/.config/qrookie/vrp-public.json` with blank `baseUri`/`password`; blank config falls back to the current public mirror.
- Bin executable is now `qrookie` - follows conventional naming standard.
- Sends `X-API-Key` header and `rclone/v1.76.0` User-Agent, to circumvent 403 errors. `apiKey` in `vrp-public.json` overrides the default key.
- Uses more current `GameList.txt` metadata file (Older `VRP-GameList.txt` still supported).

# Screenshots

<div align="center">
  <img src="screenshots/Screenshot1.png" width="640"/>
</div>
<details>
<summary>Click for more screenshots</summary>
    <div align="center">
        <img src="screenshots/Screenshot2.png" width="640"/>
        <img src="screenshots/Screenshot3.png" width="640"/>
    </div>
</details>

---

- [QRookie](#-qrookie)
- [Screenshots](#screenshots)
- [Download](#download)
  - [Arch Linux](#arch-linux)
  - [NixOS](#nixos)
  - [SteamOS And Other Linux](#steamos-and-other-linux)
  - [macOS](#macos)
- [Mirror Configuration](#mirror-configuration)
- [FAQ](#faq)
- [Develop](#develop)

---

# Download

## Arch Linux

AUR package: `qrookie-fix`

```shell
paru -S qrookie-fix
```

The PKGBUILD is also available in [`SerShef/qrookie-fix`](https://github.com/SerShef/qrookie-fix). To build it locally:

```shell
git clone https://github.com/SerShef/qrookie-fix.git
cd qrookie-fix
makepkg -si
```

## NixOS

### Install directly

```shell
nix profile install github:SerShef/QRookie
```

### Use with flake.nix

```nix
{
  inputs.qrookie_repo = {
    url = "github:SerShef/QRookie";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { nixpkgs, ... } @ inputs: {
    nixosConfigurations.HOSTNAME = nixpkgs.lib.nixosSystem {
      modules = [
        ({
          nixpkgs.overlays = [
            (final: prev: {
              qrookie_repo = inputs.qrookie_repo.packages."${prev.system}";
            })
          ];
        })
      ];
    };
  };
}
```

Then use `pkgs.qrookie_repo.qrookie` in your configuration.

## SteamOS And Other Linux

### Self-hosted Flatpak repo

The fixed fork is available from a self-hosted Flatpak repository:

```shell
flatpak remote-add --user --if-not-exists --no-gpg-verify qrookie https://sershef.github.io/QRookie
flatpak install --user qrookie io.github.glaumar.QRookie
```

A `.flatpakref` is also available at `https://sershef.github.io/QRookie/QRookie.flatpakref`.

### Flathub

The upstream Flathub package is still published as `io.github.glaumar.QRookie`:

<a href='https://flathub.org/apps/io.github.glaumar.QRookie'>
    <img width='240' alt='Download on Flathub' src='https://flathub.org/api/badge?locale=en'/>
</a>

### Flatpak Bundle

Download `QRookie.flatpak` from the [releases](https://github.com/SerShef/QRookie/releases):

```shell
flatpak install QRookie.flatpak
```

## macOS

### macOS Bundle

Download `QRookie_0.4.2_arm64.dmg` (Apple Silicon) or `QRookie_0.4.2_x86_64.dmg` (Intel) from the [releases](https://github.com/SerShef/QRookie/releases). Requires macOS 15.0 or later.

> The macOS bundles are built by CI (CircleCI for arm64, GitHub Actions for x86_64) and are ad-hoc signed (not notarized). On first launch, right-click the app and choose **Open**, or remove the quarantine attribute:
> ```shell
> xattr -dr com.apple.quarantine QRookie.app
> ```

> The macOS bundle does not include a Java runtime. If you need the `rename pkg` function, install Java separately:
> ```shell
> brew install java
> sudo ln -sfn /usr/local/opt/openjdk/libexec/openjdk.jdk /Library/Java/JavaVirtualMachines/openjdk.jdk
> ```

### Install using Nix

```shell
export NIXPKGS_ALLOW_UNSUPPORTED_SYSTEM=1

nix profile install --impure github:SerShef/QRookie \
  --extra-experimental-features nix-command \
  --extra-experimental-features flakes

ln -s ~/.nix-profile/Applications/qrookie.app /Applications
```

# Mirror Configuration

On first run, QRookie creates `~/.config/qrookie/vrp-public.json` with blank `baseUri` and `password` fields:

```json
{
  "baseUri": "",
  "password": ""
}
```

Leaving them blank uses the built-in current public mirror and API key. To use a custom mirror, edit the file:

```json
{
  "baseUri": "https://example.com/",
  "password": "base64-encoded-password",
  "apiKey": "optional-mirror-api-key"
}
```

# FAQ

## 1. Game installation failed?

QRookie does not support `install.txt`. Some games may fail to install or may not run after installation. Downloaded games are stored in:

- `~/.local/share/QRookie/` (Arch Linux, NixOS)
- `~/.var/app/io.github.glaumar.QRookie/data/QRookie/` (Flatpak)

## 2. Are all the games provided by QRookie? Are these games infected with viruses?

QRookie is a downloader for the ROOKIE public mirror. It does not scan or modify game files. Use the same caution you would for any third-party game source.

# Develop

## Arch Linux

### Install Dependencies

```shell
sudo pacman -S gcc cmake qt6-base qt6-declarative qcoro kirigami extra-cmake-modules qqc2-breeze-style xdg-utils 7zip android-tools
```

Some packages need to be downloaded from AUR:

```shell
paru -S android-sdk-build-tools android-apktool
```

### Build

```shell
cmake -B build -S . -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX='/usr'
cmake --build build --target qrookie

./build/qrookie
```

## Flatpak

### Install Runtime

```shell
flatpak install \
  runtime/org.kde.Platform/x86_64/6.9 \
  runtime/org.kde.Sdk/x86_64/6.9 \
  runtime/org.freedesktop.Sdk.Extension.openjdk21/x86_64/25.08
```

### Build Only

```shell
flatpak-builder build_flatpak io.github.glaumar.QRookie.yml --force-clean
```

### Build and Install

```shell
flatpak-builder build_flatpak io.github.glaumar.QRookie.yml --force-clean --install --user
```

### Export Flatpak Bundle

```shell
flatpak build-export export build_flatpak && flatpak build-bundle export QRookie.flatpak io.github.glaumar.QRookie --runtime-repo=https://flathub.org/repo/flathub.flatpakrepo
```

## NixOS

### Enable Flakes

Add to `/etc/nixos/configuration.nix`:

```nix
nix.settings.experimental-features = [ "nix-command" "flakes" ];
```

Then run:

```shell
sudo nixos-rebuild switch
```

### Build

```shell
nix build
./result/bin/qrookie
```

Or enter a development shell:

```shell
nix develop
cmake -B build -S .
cmake --build build --target qrookie
./build/qrookie
```

### Run Without Cloning The Repository

```shell
nix run github:SerShef/QRookie
```

## macOS

### Build with Homebrew

```shell
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
cd macOs
./buildMacOs.sh --open
```

### Build with Nix

```shell
export NIXPKGS_ALLOW_UNSUPPORTED_SYSTEM=1
nix build --impure
./result/bin/qrookie
```

Or enter a development shell:

```shell
nix develop --impure
cmake -B build -S .
cmake --build build --target qrookie
./build/qrookie
```

### Run Without Cloning The Repository

```shell
export NIXPKGS_ALLOW_UNSUPPORTED_SYSTEM=1
nix run --impure github:SerShef/QRookie
```

---

![visits](https://badges.pufler.dev/visits/SerShef/QRookie)
