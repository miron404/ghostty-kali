#!/usr/bin/env python3

import re
import subprocess
from xml.etree import ElementTree


def download(url):
    return subprocess.check_output(
        ["curl", "-fsSL", "--proto", "=https", "--retry", "3", "--max-time", "30", url]
    )


def main():
    # GitHub Releases hosts Ghostty's tip build. Stable releases are
    # announced on the official Sparkle feed.
    feed = ElementTree.fromstring(download("https://release.files.ghostty.org/appcast.xml"))
    versions = [
        item.text
        for item in feed.findall("./channel/item/{*}shortVersionString")
        if item.text and re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", item.text)
    ]
    if not versions:
        raise SystemExit("No stable Ghostty versions found in the upstream appcast")
    version = max(versions, key=lambda text: tuple(map(int, text.split("."))))

    manifest = download(
        f"https://raw.githubusercontent.com/ghostty-org/ghostty/v{version}/build.zig.zon"
    ).decode()
    zig = re.search(
        r'^\s*\.minimum_zig_version\s*=\s*"([0-9]+\.[0-9]+\.[0-9]+)"\s*,',
        manifest,
        re.MULTILINE,
    )
    if not zig:
        raise SystemExit(f"No stable Zig requirement found for Ghostty {version}")

    print(f"ghostty_version={version}")
    print(f"zig_version={zig[1]}")


if __name__ == "__main__":
    main()
