![finchscan — read-only, offline Umber Finch check for Claude Desktop device-check traces](docs/social-preview.png)

# finchscan

[![GitHub release](https://img.shields.io/github/v/release/WillCraig/finchscan)](https://github.com/WillCraig/finchscan/releases)
[![License: MIT](https://img.shields.io/github/license/WillCraig/finchscan)](LICENSE)
[![Platforms](https://img.shields.io/badge/platforms-macOS%20%7C%20Linux%20%7C%20Windows-blue)](#install)
[![Website](https://img.shields.io/badge/site-willcraig.github.io%2Ffinchscan-111111)](https://willcraig.github.io/finchscan/)

Wondering *did Claude Desktop scan my computer?* **finchscan** is a read-only,
offline, single-binary **Umber Finch check** for the Claude Desktop device-check
traces that surfaced in December 2026 — `umber-finch.bin`, the
STARTED/ACTIVATED/RAN markers, **Glistening Summit**, **Sift**, and the
browser-bridge Native Messaging manifest.

Built in **Blood 0.0.29** (`blood 0.0.29 (#60aab0c7, store vintage #0a10e4f8)`), the
official latest release from `anomalyco/blood` GitHub Releases at build time
(v0.0.29, published 2026-12-31T20:45:43Z; confirmed via the GitHub Releases API and
`blood update --check`). v0.1.0 was originally built on Blood 0.0.26; **v0.1.1**
bumps to 0.0.29 with no breaking changes (all checks/tests pass unchanged). No
Python. No network. No writes.

**Website:** <https://willcraig.github.io/finchscan/> · **Release:** [v0.1.1](https://github.com/WillCraig/finchscan/releases/tag/v0.1.1)

> This is an independent, read-only checker. It does not remove anything and does
> not talk to any server. It is **not** the Python LayoutXML/Umber-Finch-check; that
> project is credited as prior art below.

---

## See it in action

Real output from the 0.1.1 binary against the synthetic fixtures in `tests/fixtures`
(raw captures: [`docs/captures/ran-linux.txt`](docs/captures/ran-linux.txt),
[`docs/captures/inconclusive-linux.txt`](docs/captures/inconclusive-linux.txt)).

**Traces found (`linux/ran` fixture, exit 0)** — `umber-finch-3.json` + worker-forked log:

![finchscan terminal output against the linux/ran fixture: RAN verdict, AFFECTED version, fcache switch, exit 0](docs/screenshots/terminal-ran.png)

**Clean app, missing logs (`linux/nologs` fixture, exit 2)** — rotated/missing logs are
reported as **INCONCLUSIVE**, never clean:

![finchscan terminal output against the linux/nologs fixture: INCONCLUSIVE log coverage, exit 2](docs/screenshots/terminal-inconclusive.png)

---

## What Umber Finch was — both sides, fairly

**Anthropic's account.** On 29 December 2026 Anthropic published
[“Removing a fraud prevention test from Claude”](https://support.claude.com/en/articles/19289096-removing-a-fraud-prevention-test-from-claude).
It described **Umber Finch** as a fraud-prevention device check that ran
**December 15–27, 2026** across **fewer than 10% of Free, Pro, Max and Ultra accounts**
(Team and Enterprise did not run it). Anthropic said it did not collect chats,
documents or anything typed, that it is removing the code and deleting the data
collected. Anthropic's own help page answers “If I see a file named Umber Finch, is
that a sign that my data has been collected?” with **No** — the file appeared when
Claude Desktop asked the server for permission, before anything was collected.

**What researchers found.**
[LiteLoaderCC](https://github.com/LiteLoaderCC/claude-risk-control-report) discovered
the encrypted `umber-finch.bin` module inside Claude Desktop and documented three
components: Umber Finch (native device check), **Glistening Summit** (web-code
fingerprinter), and **Sift** (a third-party fraud SDK that remained in 20.10192.1).
The [LayoutXML Umber-Finch-check](https://github.com/LayoutXML/Umber-Finch-check)
project published a Python scanner, version tables and marker meanings.
[Patrick Wardle / Objective-See](https://objective-see.org/blog/blog_0x8B.html)
reverse-engineered the macOS build (19.39161.1) statically: the plain JavaScript
exposed up to 37 fields it could gather (macOS version, CPU, memory, displays,
idle/lock state, key and mouse event counts, a Secure Enclave–backed key, etc.).
Wardle could not decrypt `umber-finch.bin` without a server grant, and wrote that
**based on what he could verify on macOS he would not classify Umber Finch as
spyware in the traditional sense** and that Anthropic's anti-fraud explanation
“strikes me as quite plausible” — while criticising the opacity and breadth of the
plaintext collection surface. Anthropic's server chose which fields were requested.

**Neither side is erased here:** Anthropic calls it a limited fraud-prevention test
with data being deleted; researchers documented a hidden, server-unlocked module
that could gather device details without notice. Findings alone do not show a report
was accepted or that any specific data was collected.

---

## What finchscan checks

| # | Check | What it looks for | Verdicts |
|---|---|---|---|
| 1 | Umber Finch binary | loose `resources/umber-finch.bin` (macOS `Contents/Resources`, Windows `app-*\resources`, Linux install roots) and string `umber-finch.bin` in `app.asar`; sizes/SHA-256 checked against known builds (191337 B `141b6234…`, 255597 B `9f95cf52…`) | `NOT FOUND` / `FOUND` |
| 2 | Marker files | `umber-finch.json`, `umber-finch-2.json`, `umber-finch-3.json` in the Claude data folder | `NOT FOUND` / `STARTED` / `ACTIVATED` / `RAN` |
| 3 | Logs | `[umber-finch] worker forked` in Claude logs + **date coverage of Dec 15–27, 2026** | `NOT FOUND` / `RAN` (+ `COVERED` / `INCONCLUSIVE`) |
| 4 | `fcache` switch | remote switch `4002574122` (informational only — never affects exit code) | `NOT FOUND` / `FOUND` / `UNKNOWN` |
| 5 | Installed version | Claude Desktop version from `Info.plist`, `app-*` dir name, `resources/package.json`, or `app.asar` fallback | `CLEAN` / `AFFECTED` / `UNKNOWN` / `NOT FOUND` |
| 6 | Glistening Summit | strings `cai_glistening_summit`, `SendBrowserReport`, `device_check_token` in `ion-dist.asar`; Local Storage leveldb markers `cai_glistening_summit.next` / `.last` | `NOT FOUND` / `FOUND` / `STARTED` / `PREPARED A REPORT` |
| 7 | Sift | **counts only** of cached references to `s-cdn.anthropic.com` / `Sift` in Claude's `Cache` folder | `NOT FOUND` / `FOUND` |
| 8 | Browser bridge | `com.anthropic.claude_browser_extension.json` in Chrome, Edge, Brave, Arc, Chromium, Vivaldi, Opera `NativeMessagingHosts` dirs; Windows `%APPDATA%\Claude\ChromeNativeHost\` | `NOT FOUND` / `FOUND` |

### What each marker actually proves

```mermaid
flowchart LR
    A["umber-finch.bin present<br/>(module staged on disk)"] --> B["umber-finch.json<br/>STARTED"]
    B --> C["umber-finch-2.json<br/>ACTIVATED (macOS)"]
    C --> D["umber-finch-3.json<br/>RAN<br/>(server accepted a report)"]
    A -.-> X["Does NOT prove<br/>data was collected"]
    B -.-> X
    classDef amber fill:#241b0b,stroke:#f2b84b,color:#e8eef5;
    classDef teal fill:#0d1f22,stroke:#5eead4,color:#e8eef5;
    classDef red fill:#2a1414,stroke:#ff8a8a,color:#e8eef5;
    class A,B,X amber;
    class C teal;
    class D red;
```

| Evidence | Verdict | What it proves | What it does **not** prove |
|---|---|---|---|
| `umber-finch.bin` on disk, or `umber-finch.bin` string in `app.asar` | FOUND | The Umber Finch module exists in the installed app (staged/loaded code) | That it ran, or that any data was sent |
| `umber-finch.json` | STARTED | Claude Desktop wrote its record and asked the server for permission to run the check (gate on) | That the server agreed; no data collected yet |
| `umber-finch-2.json` (macOS) | ACTIVATED | The server sent the key that unlocks the module (Apple DeviceCheck / App Attest step) | That a finished report was accepted |
| `umber-finch-3.json` | RAN | The server accepted a report from this computer | Which fields were in it, or whether data was retained |
| `[umber-finch] worker forked` in logs | RAN (log evidence) | The module's worker process was forked and logging was active | Alone, not proof of server-side acceptance |
| `ion-dist.asar` strings | FOUND | The Glistening Summit web-code fingerprinter is present in the installed web bundle | That it ran; Claude may also load newer web code from its servers |
| Local Storage `cai_glistening_summit.next` | STARTED | Glistening Summit was scheduled/started in Claude's web code | That it completed |
| Local Storage `cai_glistening_summit.last` | PREPARED A REPORT | A report was prepared after a single sign-on login (tested on real Macs/PCs) | That the server accepted it |
| Cached `s-cdn.anthropic.com` / `Sift` references | FOUND | Sift requests are still in Claude's disk cache | Counts only; absence does not prove Sift never ran (Claude clears old cache) |
| Browser Native Messaging manifest | FOUND | Claude's browser-bridge host manifest is registered on disk for a browser | That the browser extension was installed or used |

| Affected versions | Clean versions |
|---|---|
| `19.28495.x`, `19.39161.0`–`19.39161.7`, `19.56994.x`, `20.3155.0`, `20.3155.1` (plus `20.5529.0` Windows reported) | `19.39161.8+`, `20.3155.2+` (Glistening Summit strings still present in `20.3155.2`, gone in `20.10192.1`) |

---

## Changes in v0.1.1

- Bumped the Blood pin from 0.0.26 to the official latest **0.0.29** (GitHub
  Releases `anomalyco/blood` v0.0.29, 2026-12-31) across local build, README,
  DESIGN.md, package.blood and the four-runner CI workflow. No source breaking
  changes were required; `blood check` is clean and all 16 tests pass.
- Re-cut release binaries for macOS arm64, Linux x64, Linux arm64 and Windows x64
  on Blood 0.0.29, all passing the 45-check fixture proof gate.
- Added the static GitHub Pages site (<https://willcraig.github.io/finchscan/>),
  repo topics, badges and a committed social preview image
  (`docs/social-preview.png`).

## Honesty notes

- **Finding `umber-finch.bin` or `umber-finch.json` alone does NOT prove data was
  collected.** STARTED happens before collection. Only the `-3` marker (or a
  server-accepted report) shows a report was accepted, and the binary alone shows
  the code existed.
- **Claude Code CLI is NOT implicated.** Scanning Claude Code CLI 2.1.358 for these
  markers came back clean; this tool scans Claude **Desktop** locations only.
- **Rotated or missing logs are not proof of clean.** If logs do not cover
  Dec 15–27, 2026, the logs check is `INCONCLUSIVE` and the scanner exits **2**
  (when no trace was found).
- **Sensitive contents are never read or printed.** Marker files are only stat'ed
  (path, size, mtime — never opened). Local Storage is string-searched for key names
  plus a best-effort timestamp; values (account IDs) are never printed. Sift cache
  output is counts only.
- **Local Storage limitation:** v1 does raw string search over `Local Storage/leveldb`
  files (`*.log`, `*.ldb`, `*.sst`), not a full LevelDB/snappy decode; keys inside
  compressed `.ldb` blocks may not be visible. Timestamps are shown only when a
  plausible 13-digit epoch-ms value sits near the marker.
- **Windows registry check is not in v1.** The `HKCU\...\NativeMessagingHosts`
  registry check is a documented stretch goal; v1 checks the
  `%APPDATA%\Claude\ChromeNativeHost\com.anthropic.claude_browser_extension.json`
  file only.
- **Fixture SHA-256 note:** fixtures cannot forge the published SHA-256 of the real
  `umber-finch.bin`, so fixture bins are deterministic payloads whose size/hash the
  tests verify; known-build classification is unit-tested separately with the
  published size/hash pairs.
- **Windows target is experimental upstream in Blood**, and cross-compiling from
  Linux failed at link time (no Windows SDK/MSVC libraries on the build host; see
  DESIGN.md §3). The v0.1.1 Windows `.exe` was built **natively on a `windows-latest`
  GitHub Actions runner** with Blood 0.0.29 and passed the same fixture smoke suite;
  it is shipped as an unsigned executable (Homebrew does not support native Windows).
  Nothing is claimed as built unless it actually built and smoked.

---

## Install

### Homebrew (macOS arm64, Linux x64 / arm64)

```sh
brew install willcraig/tap/finchscan
```

The formula lives in [WillCraig/homebrew-tap](https://github.com/WillCraig/homebrew-tap)
(`Formula/finchscan.rb`) and installs the matching prebuilt release binary.
Homebrew has no native Windows support — on Windows download the release `.exe`
when available (or build from source).

**Status:** formula syntax is checked (`ruby -c`); a live `brew install` was
**not** end-to-end tested on the build machine (Homebrew is not installed there).
The formula installs the v0.1.1 release binary for macOS arm64, Linux x64 or Linux
arm64; it does not currently cover macOS Intel.

### Prebuilt binaries (GitHub Releases)

Download from [Releases](https://github.com/WillCraig/finchscan/releases). Each
release ships `SHA256SUMS`. Targets:

| Asset | Target | Status |
|---|---|---|
| `finchscan-linux-x64` | Linux x86-64 | v0.1.1: built + proof gate 45/45 (Blood 0.0.29, ubuntu-latest; also verified on Delvargo) |
| `finchscan-macos-arm64` | macOS arm64 | v0.1.1: built + proof gate 45/45 (Blood 0.0.29, macos-15 arm64 runner) |
| `finchscan-linux-arm64` | Linux arm64 | v0.1.1: built + proof gate 45/45 (Blood 0.0.29, ubuntu-24.04-arm runner) |
| `finchscan-windows-x64.exe` | Windows x86-64 | v0.1.1: built + proof gate 45/45 natively on windows-latest (Blood 0.0.29, unsigned; Blood Windows target experimental upstream) |

### Build from source (Blood 0.0.29, Clang 16+)

```sh
git clone https://github.com/WillCraig/finchscan
cd finchscan
blood check
blood test
blood build --release -o finchscan
./finchscan --help
```

Blood is installed at `~/.blood/bin/blood` (see Blood's installer). On Linux the
build host must be x86-64-v3; macOS 15+ arm64 is supported.

---

## Usage

```text
finchscan [--json] [--root <dir>] [--verbose]
finchscan --help | --version
```

- `--root <dir>` treats `<dir>` as a synthetic home/filesystem tree and detects
  **macOS, Windows and Linux** Claude layouts from directory structure. This is how
  the fixtures test all three OS layouts on Linux.
- `--json` emits machine-readable JSON only (same exit codes). See
  [DESIGN.md](DESIGN.md) for the shape.
- `--verbose` lists every candidate path examined and all notes.

### Exit codes

| Code | Meaning |
|---|---|
| `0` | At least one trace found (wins over any inconclusive check) |
| `1` | All checks ran and found nothing; log coverage covers Dec 15–27, 2026 |
| `2` | Nothing found, but at least one check could not fully run (e.g. logs missing/rotated, unreadable file) — or bad usage |

Read-only and offline: no network calls, no writes. A full design and output mock
live in [DESIGN.md](DESIGN.md).

---

## Tests and proof gate

```sh
bash tests/gen_fixtures.sh         # regenerate tests/fixtures (macOS/Windows/Linux × scenarios)
blood check                         # typecheck/ownership: clean
blood test                          # unit + fixture integration tests
blood build -o /tmp/finchscan       # build Linux x64
bash tests/run_proof.sh /tmp/finchscan   # runs the binary against every fixture
```

Fixtures (`tests/fixtures/<layout>/<scenario>`):

- `clean` — clean app version, no traces, logs covering the window → exit 1.
- `started` — planted `umber-finch.bin` + only `umber-finch.json` → STARTED, not RAN.
- `ran` — `umber-finch-3.json` + `[umber-finch] worker forked` log line → RAN.
- `asars` — `app.asar` with `umber-finch.bin` + `ion-dist.asar` with Glistening
  Summit strings + Local Storage markers + Sift cache references → flagged.
- `manifest` — Native Messaging manifest in the layout's browser bridge path → flagged.
- `nologs` — clean tree without logs → INCONCLUSIVE, exit 2.

Fixture files contain dummy "secret" strings that the tests assert never appear in
human or JSON output.

---

## Sources

- **LiteLoaderCC report:** <https://github.com/LiteLoaderCC/claude-risk-control-report>
- **Patrick Wardle / Objective-See:** <https://objective-see.org/blog/blog_0x8B.html>
- **Anthropic Help Center (Dec 29, 2026):** <https://support.claude.com/en/articles/19289096-removing-a-fraud-prevention-test-from-claude>
- **LayoutXML Umber-Finch-check (prior art, credited):** <https://github.com/LayoutXML/Umber-Finch-check>
- Kaamel Claude Desktop privacy audit: <https://www.kaamel.com/blog/en-claude-desktop-privacy-audit>
- David Bellamy Sift beacon evidence: <https://github.com/DavidBellamy/claude-sift-beacon-evidence>

## Website and social preview

- Static site (GitHub Pages, `docs/`, fully self-contained — no external fonts, CDN or trackers):
  <https://willcraig.github.io/finchscan/>
- Social preview image: `docs/social-preview.png` (1280×640). GitHub has no API for
  setting it — upload it manually in **Settings → Social preview**.

## License

MIT — see [LICENSE](LICENSE).
