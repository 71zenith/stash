#!/usr/bin/env python3
"""Update versions, URLs, and SRI hashes for packages in packages/*.nix.

Uses only the Python standard library so it works anywhere without extra deps.
Respects GITHUB_TOKEN when querying the GitHub Releases API.
"""

from __future__ import annotations

import argparse
import base64
import hashlib
import json
import os
import re
import sys
import urllib.error
import urllib.request
from collections.abc import Callable
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PACKAGES_DIR = ROOT / "packages"
USER_AGENT = "stash-updater/1.0"


@dataclass(frozen=True)
class GitHubReleasePackage:
    name: str
    repo: str
    asset_template: str


GITHUB_PACKAGES: tuple[GitHubReleasePackage, ...] = (
    GitHubReleasePackage(
        name="amethyst-mod-manager",
        repo="ChrisDKN/Amethyst-Mod-Manager",
        asset_template="AmethystModManager-{version}-x86_64.AppImage",
    ),
    GitHubReleasePackage(
        name="calibre",
        repo="kovidgoyal/calibre",
        asset_template="calibre-{version}-x86_64.txz",
    ),
    GitHubReleasePackage(
        name="floorp",
        repo="Floorp-Projects/Floorp",
        asset_template="floorp-linux-x86_64.tar.xz",
    ),
    GitHubReleasePackage(
        name="heroic",
        repo="Heroic-Games-Launcher/HeroicGamesLauncher",
        asset_template="Heroic-{version}-linux-x86_64.AppImage",
    ),
    GitHubReleasePackage(
        name="leaf",
        repo="71zenith/leaf",
        asset_template="leaf-v{version}-x86_64.AppImage",
    ),
    GitHubReleasePackage(
        name="logseq",
        repo="logseq/logseq",
        asset_template="Logseq-linux-x86_64-{version}.AppImage",
    ),
    GitHubReleasePackage(
        name="modrinth",
        repo="modrinth/code",
        asset_template="Modrinth.App_{version}_amd64.AppImage",
    ),
    GitHubReleasePackage(
        name="neomacs",
        repo="eval-exec/neomacs",
        asset_template="neomacs-{version}-x86_64-unknown-linux-gnu.AppImage",
    ),
    GitHubReleasePackage(
        name="notion-electron",
        repo="anechunaev/notion-electron",
        asset_template="Notion_Electron-{version}-x86_64.AppImage",
    ),
    GitHubReleasePackage(
        name="obsidian",
        repo="obsidianmd/obsidian-releases",
        asset_template="obsidian-{version}.tar.gz",
    ),
    GitHubReleasePackage(
        name="opencode",
        repo="anomalyco/opencode",
        asset_template="opencode-linux-x64.tar.gz",
    ),
    GitHubReleasePackage(
        name="opencode-desktop",
        repo="anomalyco/opencode",
        asset_template="opencode-desktop-linux-x86_64.AppImage",
    ),
    GitHubReleasePackage(
        name="spotifast",
        repo="crmne/spotifast",
        asset_template="spotifast-{version}-x86_64.AppImage",
    ),
    GitHubReleasePackage(
        name="vesktop",
        repo="Vencord/Vesktop",
        asset_template="Vesktop-{version}.AppImage",
    ),
)

ANTIGRAVITY_CLI_MANIFEST_URL = (
    "https://antigravity-cli-auto-updater-974169037036.us-central1.run.app"
    "/manifests/linux_amd64.json"
)
ANTIGRAVITY_DOWNLOAD_URL = "https://antigravity.google/download/"
ANTIGRAVITY_HUB_RE = re.compile(
    r"https://storage\.googleapis\.com/antigravity-public/antigravity-hub/"
    r"(\d+\.\d+\.\d+(?:[-+.\w]*))-(\d+)/linux-x64/Antigravity\.AppImage"
)
CLAUDE_CODE_BASE_URL = "https://downloads.claude.ai/claude-code-releases"
LMSTUDIO_LATEST_URL = "https://lmstudio.ai/download/latest/linux/x64"
ELEMENT_POOL_URL = "https://packages.element.io/debian/pool/main/e/element-desktop/"
ELEMENT_DEB_RE = re.compile(
    r'element-desktop_([0-9]+\.[0-9]+\.[0-9]+(?:[^"<>\s]*))_amd64\.deb'
)
LMSTUDIO_URL_RE = re.compile(
    r"https://installers\.lmstudio\.ai/linux/x64/([^/]+)/LM-Studio-[^/]+-x64\.AppImage"
)
SHA256_HEX_RE = re.compile(r"^[0-9a-fA-F]{64}$")


def make_request(url: str, *, github_api: bool = False) -> urllib.request.Request:
    headers = {"User-Agent": USER_AGENT}
    if github_api:
        headers["Accept"] = "application/vnd.github+json"
        token = os.environ.get("GITHUB_TOKEN") or os.environ.get("GH_TOKEN")
        if token:
            headers["Authorization"] = f"Bearer {token}"
    return urllib.request.Request(url, headers=headers)


def fetch_bytes(url: str, *, github_api: bool = False) -> bytes:
    with urllib.request.urlopen(make_request(url, github_api=github_api), timeout=60) as resp:
        return resp.read()


def fetch_json(url: str, *, github_api: bool = False) -> dict:
    return json.loads(fetch_bytes(url, github_api=github_api).decode("utf-8"))


def sha256_sri_from_url(url: str) -> str:
    digest = hashlib.sha256()
    with urllib.request.urlopen(make_request(url), timeout=300) as resp:
        while chunk := resp.read(1024 * 1024):
            digest.update(chunk)
    return "sha256-" + base64.b64encode(digest.digest()).decode("ascii")


def hex_to_sri(algo: str, hex_digest: str) -> str:
    return f"{algo}-" + base64.b64encode(bytes.fromhex(hex_digest)).decode("ascii")


def read_field(text: str, field: str, path: Path) -> str:
    match = re.search(rf'\b{re.escape(field)}\s*=\s*"([^"]+)"\s*;', text)
    if not match:
        raise ValueError(f"Could not find {field} in {path}")
    return match.group(1)


def replace_field(text: str, field: str, new_value: str, path: Path) -> str:
    pattern = re.compile(rf'(\b{re.escape(field)}\s*=\s*")[^"]+("\s*;)')
    new_text, count = pattern.subn(
        lambda m: f"{m.group(1)}{new_value}{m.group(2)}", text, count=1
    )
    if count != 1:
        raise ValueError(f"Could not replace {field} in {path}")
    return new_text


def has_fake_hash(text: str) -> bool:
    return bool(re.search(r"\bhash\s*=\s*lib\.fakeHash\s*;", text))


def replace_hash_field(text: str, field: str, new_value: str, path: Path) -> str:
    if has_fake_hash(text) and field == "hash":
        new_text, count = re.subn(
            r"(\bhash\s*=\s*)lib\.fakeHash(\s*;)",
            lambda m: f'{m.group(1)}"{new_value}"{m.group(2)}',
            text,
            count=1,
        )
        if count == 1:
            return new_text
    return replace_field(text, field, new_value, path)


def update_github_package(pkg: GitHubReleasePackage, *, check_only: bool) -> str:
    path = PACKAGES_DIR / f"{pkg.name}.nix"
    text = path.read_text(encoding="utf-8")
    current_version = read_field(text, "version", path)

    release = fetch_json(
        f"https://api.github.com/repos/{pkg.repo}/releases/latest",
        github_api=True,
    )
    tag = release["tag_name"]
    latest_version = tag.removeprefix("v")

    if latest_version == current_version and not has_fake_hash(text):
        return f"up-to-date ({current_version})"

    asset_name = pkg.asset_template.format(version=latest_version)
    asset = next(
        (a for a in release.get("assets", []) if a.get("name") == asset_name),
        None,
    )
    if asset is None:
        raise ValueError(
            f"Asset {asset_name!r} not found in {pkg.repo} release {tag}"
        )

    if check_only:
        if has_fake_hash(text):
            return f"hash missing (latest: {latest_version})"
        return f"update available: {current_version} -> {latest_version}"

    digest = asset.get("digest") or ""
    if digest.startswith("sha256:"):
        new_hash = hex_to_sri("sha256", digest.removeprefix("sha256:"))
    else:
        new_hash = sha256_sri_from_url(asset["browser_download_url"])

    new_text = replace_field(text, "version", latest_version, path)
    new_text = replace_hash_field(new_text, "hash", new_hash, path)
    path.write_text(new_text, encoding="utf-8")
    return f"updated: {current_version} -> {latest_version}"


def update_antigravity_cli(*, check_only: bool) -> str:
    path = PACKAGES_DIR / "antigravity-cli.nix"
    text = path.read_text(encoding="utf-8")
    current_version = read_field(text, "version", path)
    current_url = read_field(text, "url", path)

    manifest = fetch_json(ANTIGRAVITY_CLI_MANIFEST_URL)
    latest_version = manifest["version"]
    latest_url = manifest["url"]
    new_url_template = latest_url.replace(
        f"/{latest_version}-", "/${finalAttrs.version}-", 1
    )

    if (
        latest_version == current_version
        and new_url_template == current_url
        and not has_fake_hash(text)
    ):
        return f"up-to-date ({current_version})"

    if check_only:
        if has_fake_hash(text):
            return f"hash missing (latest: {latest_version})"
        return f"update available: {current_version} -> {latest_version}"

    new_hash = hex_to_sri("sha512", manifest["sha512"])
    new_text = replace_field(text, "version", latest_version, path)
    new_text = replace_field(new_text, "url", new_url_template, path)
    new_text = replace_hash_field(new_text, "hash", new_hash, path)
    path.write_text(new_text, encoding="utf-8")
    return f"updated: {current_version} -> {latest_version}"


def update_antigravity_hub(*, check_only: bool) -> str:
    path = PACKAGES_DIR / "antigravity-hub.nix"
    text = path.read_text(encoding="utf-8")
    current_version = read_field(text, "version", path)
    current_url = read_field(text, "url", path)

    html = fetch_bytes(ANTIGRAVITY_DOWNLOAD_URL).decode("utf-8", errors="replace")
    match = ANTIGRAVITY_HUB_RE.search(html)
    if not match:
        raise ValueError(
            f"Could not find Antigravity.AppImage URL on {ANTIGRAVITY_DOWNLOAD_URL}"
        )

    latest_version, build_id = match.group(1), match.group(2)
    latest_url = match.group(0)
    new_url_template = (
        "https://storage.googleapis.com/antigravity-public/antigravity-hub/"
        f"${{finalAttrs.version}}-{build_id}/linux-x64/Antigravity.AppImage"
    )

    if (
        latest_version == current_version
        and new_url_template == current_url
        and not has_fake_hash(text)
    ):
        return f"up-to-date ({current_version})"

    if check_only:
        if has_fake_hash(text):
            return f"hash missing (latest: {latest_version})"
        return f"update available: {current_version} -> {latest_version}"

    new_hash = sha256_sri_from_url(latest_url)
    new_text = replace_field(text, "version", latest_version, path)
    new_text = replace_field(new_text, "url", new_url_template, path)
    new_text = replace_hash_field(new_text, "hash", new_hash, path)
    path.write_text(new_text, encoding="utf-8")
    return f"updated: {current_version} -> {latest_version}"


def update_claude_code(*, check_only: bool) -> str:
    path = PACKAGES_DIR / "claude-code.nix"
    text = path.read_text(encoding="utf-8")
    current_version = read_field(text, "version", path)

    latest_version = fetch_bytes(f"{CLAUDE_CODE_BASE_URL}/latest").decode("utf-8").strip()
    if latest_version == current_version and not has_fake_hash(text):
        return f"up-to-date ({current_version})"

    if check_only:
        if has_fake_hash(text):
            return f"hash missing (latest: {latest_version})"
        return f"update available: {current_version} -> {latest_version}"

    manifest = fetch_json(f"{CLAUDE_CODE_BASE_URL}/{latest_version}/manifest.zst.json")
    checksum = manifest["platforms"]["linux-x64"]["checksum"]
    if not SHA256_HEX_RE.match(checksum):
        raise ValueError(f"Invalid SHA-256 checksum for claude-code: {checksum!r}")

    new_text = replace_field(text, "version", latest_version, path)
    new_text = replace_hash_field(new_text, "sha256", checksum, path)
    path.write_text(new_text, encoding="utf-8")
    return f"updated: {current_version} -> {latest_version}"


def update_lmstudio(*, check_only: bool) -> str:
    path = PACKAGES_DIR / "lmstudio.nix"
    text = path.read_text(encoding="utf-8")
    current_version = read_field(text, "version", path)

    req = urllib.request.Request(
        LMSTUDIO_LATEST_URL,
        method="HEAD",
        headers={"User-Agent": USER_AGENT},
    )
    with urllib.request.urlopen(req, timeout=60) as resp:
        effective_url = resp.geturl()

    match = LMSTUDIO_URL_RE.match(effective_url)
    if not match:
        raise ValueError(f"Unexpected LM Studio redirect URL: {effective_url!r}")
    latest_version = match.group(1)

    if latest_version == current_version and not has_fake_hash(text):
        return f"up-to-date ({current_version})"

    if check_only:
        if has_fake_hash(text):
            return f"hash missing (latest: {latest_version})"
        return f"update available: {current_version} -> {latest_version}"

    new_hash = sha256_sri_from_url(effective_url)
    new_text = replace_field(text, "version", latest_version, path)
    new_text = replace_hash_field(new_text, "hash", new_hash, path)
    path.write_text(new_text, encoding="utf-8")
    return f"updated: {current_version} -> {latest_version}"


def update_element_desktop(*, check_only: bool) -> str:
    path = PACKAGES_DIR / "element-desktop.nix"
    text = path.read_text(encoding="utf-8")
    current_version = read_field(text, "version", path)
    current_has_fake = has_fake_hash(text)

    html = fetch_bytes(ELEMENT_POOL_URL).decode("utf-8", errors="replace")
    candidates = [
        v
        for v in set(ELEMENT_DEB_RE.findall(html))
        if not re.search(r"[~-](rc|alpha|beta)", v, re.IGNORECASE)
    ]
    versions = sorted(
        candidates,
        key=lambda v: [int(x) if x.isdigit() else 0 for x in re.split(r"[.\-+~]", v)],
    )
    if not versions:
        raise ValueError(f"No stable element-desktop amd64 .deb found at {ELEMENT_POOL_URL}")

    latest_version = versions[-1]
    if latest_version == current_version and not current_has_fake:
        return f"up-to-date ({current_version})"

    if check_only:
        if current_has_fake:
            return f"hash missing (latest: {latest_version})"
        return f"update available: {current_version} -> {latest_version}"

    deb_url = f"{ELEMENT_POOL_URL}element-desktop_{latest_version}_amd64.deb"
    new_hash = sha256_sri_from_url(deb_url)
    new_text = replace_field(text, "version", latest_version, path)
    new_text = replace_hash_field(new_text, "hash", new_hash, path)
    path.write_text(new_text, encoding="utf-8")
    return f"updated: {current_version} -> {latest_version}"


def build_updaters() -> dict[str, Callable[..., str]]:
    updaters: dict[str, callable] = {}
    for pkg in GITHUB_PACKAGES:
        updaters[pkg.name] = lambda check_only, p=pkg: update_github_package(
            p, check_only=check_only
        )
    updaters["antigravity-cli"] = update_antigravity_cli
    updaters["antigravity-hub"] = update_antigravity_hub
    updaters["claude-code"] = update_claude_code
    updaters["element-desktop"] = update_element_desktop
    updaters["lmstudio"] = update_lmstudio
    return updaters


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--check",
        action="store_true",
        help="Check for updates without modifying any files.",
    )
    parser.add_argument(
        "packages",
        nargs="*",
        help="Specific package names to update (defaults to all).",
    )
    args = parser.parse_args()

    updaters = build_updaters()
    selected = args.packages or sorted(updaters)

    unknown = [name for name in selected if name not in updaters]
    if unknown:
        print(f"Unknown packages: {', '.join(unknown)}", file=sys.stderr)
        print(f"Available: {', '.join(sorted(updaters))}", file=sys.stderr)
        return 2

    failures = 0
    for name in selected:
        try:
            status = updaters[name](check_only=args.check)
            print(f"{name}: {status}")
        except (urllib.error.URLError, KeyError, ValueError, OSError) as exc:
            failures += 1
            print(f"{name}: ERROR: {exc}", file=sys.stderr)

    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
