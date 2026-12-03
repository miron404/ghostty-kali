
![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/mkasberg/ghostty-ubuntu/total)
![GitHub Release](https://img.shields.io/github/v/release/mkasberg/ghostty-ubuntu)
![GitHub Release Date](https://img.shields.io/github/release-date/mkasberg/ghostty-ubuntu)

![Ghostty Logo](ghostty-logo.png)

# Ghostty for Kali Linux and Ubuntu

This repository builds unofficial native packages (.deb) for
[Ghostty](https://ghostty.org) on Kali Linux, Debian, and Ubuntu, and provides
packaging for the Ubuntu PPA.

The [Ghostty source code](https://github.com/ghostty-org/ghostty) is maintained
upstream.

## Kali Linux Rolling (amd64)

1. Download the `ghostty_*_amd64_kali-rolling.deb` and `SHA256SUMS` assets from
   the same `kali-v*` release on the [Releases page](https://github.com/miron404/ghostty-kali/releases).
2. Open a terminal in the download directory, verify the checksum, and install
   the package. APT installs its dependencies from your Kali repositories.

   ```sh
   sha256sum --check SHA256SUMS &&
     sudo apt update &&
     sudo apt install ./ghostty_*_amd64_kali-rolling.deb
   ghostty --version
   ```

3. Launch Ghostty from your application menu or run `ghostty` in your graphical
   session.

To upgrade, download the two assets from the new release into a fresh directory
and repeat the installation. The [Kali Rolling workflow](.github/workflows/kali-rolling.yml)
checks for a new stable Ghostty release daily at 02:37 UTC. It builds in the
official `kalilinux/kali-rolling` image, using Kali packages for system
dependencies and the signed upstream Zig compiler required by Ghostty.

Use **Actions → Kali Rolling → Run workflow** to build on demand. On the
repository's default branch, the **publish** option publishes a new release if
the installation and Xvfb tests pass. Each build also uploads the tested DEB as
a workflow artifact.

> [!NOTE]
> [Ghostty is in the official Ubuntu
> repositories](https://launchpad.net/ubuntu/+source/ghostty) for Ubuntu 26.04+.
> To install Ghostty from the Ubuntu repositories, just run `sudo apt install
> ghostty`. However, that version may lag behind the latest Ghostty release. As
> of May, 2026, the official Ubuntu repositories provide Ghostty 1.3.0 and the
> PPA below provides Ghostty 1.3.1. If the official Ubuntu packages are recent
> enough for you, that may be the better option. If you want the most recent
> version of Ghostty, the PPA below will allow you to install it.

## Ubuntu PPA installation and updates

:rocket: Add the [Launchpad PPA](https://launchpad.net/~mkasberg/+archive/ubuntu/ghostty-ubuntu)
and install Ghostty:

```sh
sudo add-apt-repository ppa:mkasberg/ghostty-ubuntu
sudo apt update
sudo apt install ghostty
```

After adding the PPA and installing Ghostty, updates will happen automatically
via apt!

## Supported Operating Systems

We provide amd64 and and arm64 builds for:

 - Ubuntu 26.10 Stonking Stingray
 - Ubuntu 26.04 Resolute Raccoon
 - Ubuntu 24.04 LTS Noble Numbat (up to Ghostty 1.3.1)
 - Debian Forky
 - Debian Trixie

## Alternative Installation Methods

The PPA above is the recommended installation method for anyone who can use it.
If you can't use the PPA, or don't want to use the PPA, or your distribution
isn't compatible with the PPA, you can try one of the alternative installation
methods below.

### Curl Install/Update

:zap: Just paste this into your terminal and run it!

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/mkasberg/ghostty-ubuntu/HEAD/install.sh)"
```

### Manual Installation

If you prefer to download and install the package manually instead of running the short script above, here are instructions.

1. Download the .deb package for your Ubuntu version from our
   [Releases](https://github.com/mkasberg/ghostty-ubuntu/releases) page. Make sure
   you get the correct OS, version, and arch (amd64/arm64).

2. Install the downloaded .deb package.

   ```sh
   sudo apt-get install ./ghostty_*.deb
   ```

### Updating

To update to a new version, just follow any of the installation methods above. There's no need to uninstall the old version; it will be updated correctly.

## Contributing

I want to have an easy-to-install Ghostty package for Ubuntu, so I'm doing what
I can to make it happen. (Ghostty [relies on the
community](https://ghostty.org/docs/install/binary) to produce non-macOS
packages.) I'm sure the scripts I have so far can be improved, so please open an
issue or PR if you notice any problems!

GitHub Actions will run CI on each PR to test that we can produce a build, and
the GitHub workflows at [binary-build.yml](.github/workflows/binary-build.yml),
[ppa-build-zig.yml](.github/workflows//ppa-build-zig.yml), and
[ppa-build-ghostty.yml](.github/workflows/ppa-build-ghostty.yml) are the most
up-to-date documentation of the build process.

If you want to build locally, the binary build is the easier. At a high level,
you can build the Docker image to get a build environment for any Ubuntu version
(if you don't want to use your laptop as the build environment).

```bash
docker build -t ghostty-ubuntu:latest --build-arg DISTRO=ubuntu --build-arg DISTRO_VERSION=26.04 --build-arg ZIG_VERSION=0.17.1 build-binary/
```

Then you can use that build environment to produce a binary .deb package.

```bash
docker run --rm -v$PWD:/workspace -w /workspace ghostty-ubuntu:latest /bin/bash build-binary/build-ghostty.sh
```

Alternatively, you can try running [build-ghostty.sh](build-binary/build-ghostty.sh) on your
own system, but you'll have to have all the build dependencies installed as in
the [Dockerfile](build-binary/Dockerfile).

Building the PPA package locally is left as an exercise for the reader.
