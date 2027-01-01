# FinchScan — Design

Read-only, offline, single-binary scanner for the Claude Desktop device-check traces
published around December 2026 (Umber Finch, Glistening Summit, Sift, browser bridge).
Built in **Blood 0.0.29** (`blood 0.0.29 (#60aab0c7, store vintage #0a10e4f8)`).
History: the initial spike/v0.1.0 build ran on Blood 0.0.26 (`#9278c48e`) because
0.0.26 was installed on Delvargo when 0.0.28 was expected. The follow-up pass
checked the official latest release via the `anomalyco/blood` GitHub Releases API
(v0.0.29, published 2026-12-31T20:45:43Z; `blood update --check` agreed), updated
Delvargo to 0.0.29, and re-verified finchscan unchanged (no breaking changes hit).

No network calls. No writes. No file contents that could hold an account ID, device
token, chat title or URL are ever printed.

---

## 1. Output format

Flags:

| Flag | Meaning |
|---|---|
| `--json` | Machine-readable JSON on stdout (nothing else on stdout; exit code unchanged) |
| `--root <dir>` | Scan `<dir>` as a synthetic home/filesystem tree (see §2) |
| `--verbose` | Print every candidate path examined, layouts, hashes, log files, coverage dates |
| `--help` / `-h` | Usage text, exit 0 |
| `--version` / `-V` | Version text, exit 0 |

Unknown flags are an error (exit 2 before scanning; nothing scanned).

### Exit codes

| Code | Meaning |
|---|---|
| `0` | At least one trace was found (checks 1, 2, 3, 6, 7, or 8 report a trace). Takes precedence over inconclusive checks. Informational check 4 never affects the code; check 5 (version) alone is not a trace. |
| `1` | Every check ran and found nothing — including that log coverage covers the affected window Dec 15–27, 2026. |
| `2` | Nothing was found, but at least one check could not fully run (log coverage does not cover Dec 15–27, 2026, or a file/directory that should be checked could not be read) **or** bad CLI usage. |

### Per-check verdicts (plain language)

Verdict vocabulary: `NOT FOUND`, `FOUND`, `STARTED`, `ACTIVATED`, `RAN`,
`PREPARED A REPORT`; version check uses `NOT FOUND`, `AFFECTED`, `CLEAN`, `UNKNOWN`.
Each check states in plain words what its verdict means, and ends with what it does
*not* prove where relevant.

| # | Check | Verdicts | Evidence shown |
|---|---|---|---|
| 1 | Umber Finch binary (`resources/umber-finch.bin` loose, and string `umber-finch.bin` in `app.asar`) | `NOT FOUND` / `FOUND` | Path, size, mtime (UTC); SHA-256 for every loose `.bin`; whether it matches a published known build (191337 B `141b6234…`, 255597 B `9f95cf52…`) or an unknown build; `app.asar` path/size/mtime and hit count |
| 2 | Marker files in Claude data folders (`umber-finch.json` = STARTED, `umber-finch-2.json` = ACTIVATED (macOS), `umber-finch-3.json` = RAN) | `NOT FOUND` / `STARTED` / `ACTIVATED` / `RAN` (highest marker found) | Path, size, mtime only. **Contents are never read or printed** (account-ID hash / device token) |
| 3 | Claude logs: string `[umber-finch] worker forked` | `NOT FOUND` / `RAN` | Log path, match count; log date coverage; explicit INCONCLUSIVE warning if coverage does not span Dec 15–27, 2026 |
| 4 | `fcache` remote switch `4002574122` (informational only) | `NOT FOUND` / `FOUND` / `UNKNOWN` | Path, size, mtime, on/off/not-listed and last-saved time if the gzip payload decodes; never affects exit code |
| 5 | Installed Claude Desktop version | `NOT FOUND` / `AFFECTED` / `CLEAN` / `UNKNOWN` | Install path, version, how it was obtained (Info.plist, `app-*` dir name, `resources/package.json`, or `app.asar` fallback); affected list and clean thresholds |
| 6 | Glistening Summit: strings `cai_glistening_summit`, `SendBrowserReport`, `device_check_token` in `ion-dist.asar`; Local Storage leveldb markers `.next` (STARTED) / `.last` (PREPARED A REPORT) | `NOT FOUND` / `FOUND` / `STARTED` / `PREPARED A REPORT` | `ion-dist.asar` path/size/mtime and which strings are present; leveldb file path/size/mtime, marker names, timestamps only if a plausible epoch-ms value is readable. **Values are never printed** |
| 7 | Sift: cached requests referencing `s-cdn.anthropic.com` / `Sift` in Claude's Cache folder | `NOT FOUND` / `FOUND` | Counts only (occurrences of `s-cdn.anthropic.com`, occurrences of `Sift`, files scanned, bytes scanned). No URLs, titles, IDs |
| 8 | Browser bridge `com.anthropic.claude_browser_extension.json` under NativeMessagingHosts for Chrome, Edge, Brave, Arc, Chromium, Vivaldi, Opera; Windows also `%APPDATA%\Claude\ChromeNativeHost\` | `NOT FOUND` / `FOUND` | Path, size, mtime. Windows registry check is **not in v1** (documented stretch goal) |

Check 2 marker meanings: `umber-finch.json` = STARTED (written before server
permission request, gate on); `umber-finch-2.json` = ACTIVATED (macOS only, Apple
DeviceCheck/App Attest step, key arrived); `umber-finch-3.json` = RAN (server
accepted a report — the one that matters). Finding the `.bin` or
`umber-finch.json` alone does **not** prove data was collected.

### Human output mock — trace found (STARTED + browser bridge)

```text
finchscan 0.1.1 — read-only, offline Claude Desktop trace scanner
Scan root: /tmp/home (--root)   Layouts detected: macos

[1] Umber Finch binary ................................... FOUND
    LOOSE  /tmp/home/Applications/Claude.app/Contents/Resources/umber-finch.bin
           size 191337 bytes, mtime 2026-12-20 10:11:12Z
           sha256 141b6234bb2e3268fba32ae5892e7c3b7ad53dddcb2d2e624c09720002818429
           matches published known build 19.39161.4 (191337 B)
    Meaning: the Umber Finch native module was present on disk (staged or loaded).

[2] Umber Finch marker files ............................. STARTED
    STARTED    /tmp/home/Library/Application Support/Claude/umber-finch.json
               size 112 B, mtime 2026-12-16 09:00:00Z
               written before the server permission request (gate on)
    (contents are never read or printed — they may hold an account-ID hash / device token)
    Meaning: STARTED only — no ACTIVATED (-2) or RAN (-3) marker found.

[3] Umber Finch logs ("[umber-finch] worker forked") ..... NOT FOUND
    Log coverage: INCONCLUSIVE — log dates span 2026-12-28 .. 2026-12-31, which does not cover Dec 15–27, 2026.
    ! INCONCLUSIVE: rotated or missing logs are NOT proof of clean. This does not rule out the Dec 15–27, 2026 test window.

[4] fcache remote switch 4002574122 (informational) ...... FOUND
    /tmp/home/Library/Application Support/Claude/fcache (size 96 B, mtime 2026-12-20 10:00:00Z)
    switch 4002574122 = on, as of 2026-12-20 10:00:00Z
    (informational only — never affects the exit code)

[5] Installed Claude Desktop version ..................... AFFECTED
    /tmp/home/Applications/Claude.app — version 19.39161.4 (from Contents/Info.plist)
    AFFECTED: in published affected range (19.28495.x, 19.39161.0–.7, 19.56994.x, 20.3155.0/.1, 20.5529.0 Windows).
    (published clean versions: 19.39161.8+ / 20.3155.2+)

[6] Glistening Summit (web code + Local Storage) ........ NOT FOUND
    No ion-dist.asar found; no Local Storage leveldb markers found.

[7] Sift cached requests ................................ NOT FOUND
    0 references to s-cdn.anthropic.com, 0 to Sift, in 0 cache files (0 bytes scanned)
    (counts only — no chat titles, URLs or account IDs are ever printed)

[8] Browser bridge Native Messaging manifests ........... FOUND
    FOUND  /tmp/home/Library/Application Support/Google/Chrome/NativeMessagingHosts/com.anthropic.claude_browser_extension.json
           size 123 B, mtime 2026-12-20 10:00:00Z

RESULT: TRACES FOUND — Umber Finch binary present; Umber Finch STARTED; browser bridge manifest present.
Note: finding the .bin or umber-finch.json alone does not prove collection.
Exit code: 0
```

### Human output mock — clean

```text
finchscan 0.1.1 — read-only, offline Claude Desktop trace scanner
Scan root: /tmp/clean (--root)   Layouts detected: linux

[1] Umber Finch binary ................................... NOT FOUND
[2] Umber Finch marker files ............................. NOT FOUND
[3] Umber Finch logs ("[umber-finch] worker forked") ..... NOT FOUND
    Log coverage: COVERED 2026-12-10 .. 2026-12-31 (covers Dec 15–27, 2026)
[4] fcache remote switch 4002574122 (informational) ...... NOT FOUND
[5] Installed Claude Desktop version ..................... CLEAN
    /tmp/clean/.local/share/claude-desktop — version 20.10192.1 (from resources/package.json)
[6] Glistening Summit (web code + Local Storage) ........ NOT FOUND
[7] Sift cached requests ................................ NOT FOUND
[8] Browser bridge Native Messaging manifests ........... NOT FOUND

RESULT: NO TRACES FOUND — all checks ran and log coverage covers Dec 15–27, 2026.
Exit code: 1
```

### Human output mock — inconclusive (no logs covering the window)

```text
finchscan 0.1.1 — read-only, offline Claude Desktop trace scanner
Host scan: /home/delvargo   Layouts detected: none

[1] Umber Finch binary ................................... NOT FOUND
[2] Umber Finch marker files ............................. NOT FOUND
[3] Umber Finch logs ("[umber-finch] worker forked") ..... NOT FOUND
    Log coverage: INCONCLUSIVE — no Claude logs found.
    ! INCONCLUSIVE: logs do not cover Dec 15–27, 2026 (missing or rotated). A clean log result here is NOT proof of clean.
...
RESULT: INCONCLUSIVE — no traces found, but 1 check could not fully run: log coverage does not cover Dec 15–27, 2026.
Exit code: 2
```

### JSON shape (`--json`)

```json
{
  "tool": "finchscan",
  "version": "0.1.1",
  "mode": "root",
  "root": "/path/to/root",
  "layouts_detected": ["macos"],
  "result": "TRACES FOUND",
  "exit_code": 0,
  "inconclusive_reasons": [],
  "checks": [
    {
      "id": 1,
      "name": "umber_finch_binary",
      "verdict": "FOUND",
      "inconclusive": false,
      "summary": "Loose resources/umber-finch.bin present (1) or app.asar string present (0).",
      "evidence": [
        {
          "kind": "loose_bin",
          "path": "...",
          "size": 191337,
          "mtime": "2026-12-20 10:11:12Z",
          "sha256": "141b6234...",
          "known_build": "19.39161.4"
        }
      ]
    }
  ],
  "log_coverage": {
    "covered": false,
    "from": "2026-12-28",
    "to": "2026-12-31",
    "warning": "logs do not cover Dec 15-27, 2026"
  },
  "installed_version": { "version": "19.39161.4", "verdict": "AFFECTED", "source": "Info.plist" }
}
```

All evidence entries include path, size, mtime where applicable, sha256 for loose
`.bin` files. Strings are escaped properly.

---

## 2. `--root <dir>` testability design

`--root <dir>` makes `<dir>` act as the machine tree to scan, so macOS, Windows and
Linux layouts are all testable with fixtures on Linux. No host-OS branch is needed
to test any layout.

Layouts recognised from directory structure under `<dir>`:

| Layout | Home-relative (under `<dir>`) | System-style (under `<dir>`) |
|---|---|---|
| macOS | `Library/Application Support/Claude`, `Library/Logs/Claude`, `Library/Application Support/<browser>/NativeMessagingHosts`, `Applications/Claude.app/Contents/{Info.plist,Resources}` | `Applications/Claude.app/Contents/Resources` |
| Windows | `AppData/Roaming/Claude`, `AppData/Roaming/Claude/logs`, `AppData/Roaming/Claude/ChromeNativeHost`, `AppData/Local/Claude-Data`, `AppData/Local/Claude-Data/logs`, `AppData/Local/AnthropicClaude/app-*/resources`, `AppData/Local/Packages/*Claude*/…` (best-effort) | `Program Files/WindowsApps/Claude*/app/resources` (best-effort, ignored if unreadable) |
| Linux | `.config/Claude`, `.config/Claude/logs`, `.config/<browser>/NativeMessagingHosts`, `.local/share/<install>/resources`, `.local/share/claude*/resources` | `usr/lib/claude*/resources`, `usr/share/claude*/resources`, `opt/<install>/resources` |

Rules:

- `<dir>` doubles as the user's home and as the filesystem prefix for system-style
  install roots (`Applications`, `usr/lib`, `usr/share`, `opt`, `Program Files`).
  Fixtures therefore look like `tests/fixtures/<layout>/<scenario>/…` without
  needing root privileges or host-specific paths.
- A layout is reported as **detected** if any layout-specific Claude path, app
  resources path or NativeMessagingHosts manifest exists in the tree. All three
  layouts are scanned in one pass under `--root`; multiple may be detected.
- Without `--root` (host mode): `home = $HOME` (or `%USERPROFILE%`), plus host
  system install roots (`/Applications/Claude.app`, `/usr/lib/claude*`,
  `/opt/*/resources`, Windows `AnthropicClaude/app-*` and best-effort
  `Program Files/WindowsApps`). The same path tables are reused with absolute
  prefixes. Delvargo (Linux) is scanned in host mode.
- Missing paths are **not** IO errors: they simply mean "not found". A path that
  exists but fails to list/read marks that check inconclusive. Windows registry
  check is explicitly out of scope for v1.

Log coverage window: logs are scanned for `YYYY-MM-DD` dates in their contents
(not mtimes, so git checkouts and copies don't fake coverage). Coverage is
**COVERED** only if the earliest date ≤ 2026-12-15 and latest date ≥ 2026-12-27;
otherwise **INCONCLUSIVE** (rotated logs != clean). A clean fixture therefore
includes log lines dated across the window.

Version detection precedence: macOS `Contents/Info.plist`
(`CFBundleShortVersionString`), Windows `app-<version>` directory segment,
`resources/package.json` `"version"`, then `app.asar` `"version":"…"` fallback.
Version classification is a pure function, unit-tested with the whole published
affected/clean list.

Fixtures (generated by `tests/gen_fixtures.sh`, committed):

- `macos/`, `windows/`, `linux/` × five scenarios:
  - `clean` — clean app version (20.10192.1 for mac / 20.10192.1 win / 20.10192.1 linux),
    no `.bin`, clean `app.asar`/`ion-dist.asar`, logs spanning 2026-12-10..2026-12-31,
    no markers → exit 1.
  - `started` — affected version, loose `resources/umber-finch.bin` fixture payload
    (known size+SHA-256 to the test) + only `umber-finch.json` (+ logs covering the
    window) → exit 0, check 1 FOUND, check 2 STARTED (not RAN).
  - `ran` — `umber-finch-3.json` (with secret-looking dummy content that tests
    assert never appears in output) + log line `2026-12-20 10:00:00 [info] [umber-finch] worker forked`
    → exit 0, check 2 RAN, check 3 RAN.
  - `asars` — `app.asar` containing `umber-finch.bin` + `ion-dist.asar` containing
    `cai_glistening_summit`, `SendBrowserReport`, `device_check_token` + Local Storage
    `cai_glistening_summit.next`/`.last` with dummy value + timestamp → checks 1 and 6 flagged.
  - `manifest` — `com.anthropic.claude_browser_extension.json` in the OS's browser
    bridge location → exit 0, check 8 FOUND.

Note: fixtures cannot reproduce the published SHA-256 of the real `.bin` (preimage),
so the fixture `.bin` is a deterministic payload whose size/SHA-256 are known to the
test; the scanner reports its actual size + SHA-256 and says "not a published known
build". Known-build classification is additionally unit-tested with the published
size/hash pairs/triples.

---

## 3. Blood capability spike (recorded before coding)

Pinned Blood: **0.0.29** (`blood 0.0.29 (#60aab0c7, store vintage #0a10e4f8)`),
Clang 23.1.5 on Linux x86-64 (Omarchy). The capability spike below was originally
run on 0.0.26 (`#9278c48e`, the version installed when 0.0.28 was expected); the
same code was re-verified unchanged on 0.0.29 (official latest via GitHub Releases
v0.0.29 and `blood update --check`): `blood check` clean, 16/16 tests pass, no
breaking changes in the std APIs used.

| Capability | Result | Evidence |
|---|---|---|
| (a) SHA-256 | **YES** | `std.crypto.sha256([u8]) -> [u8; 32]` and streaming `std.crypto.Sha256` (`new/update/finish`). Spike test: `sha256("abc") == ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad` passed. |
| (b) Recursive directory walking | **YES** | `std.sys.Fs.list`, `Fs.stat` (`FileKind.File/Dir/Symlink`, `len`, `modified`), `std.path.join`. Spike recursive walk over the package returned 5 files; fixtures use this. |
| (c) Binary string search | **YES** | No std `memmem`, but a ~15-line byte-offset scanner over `[u8]` (`find_bytes`, `count_occurrences`) compiles/tests cleanly; used for asar, logs, leveldb, cache and `[u8]` gzip. |
| (d) `blood build --target windows-x64` | **NO (link fails)** | Compiles for the target, then native link fails: `lld-link: error: could not open 'kernel32.lib'` (also `synchronization.lib`, `bcrypt.lib`, `ws2_32.lib`, `legacy_stdio_definitions.lib`, `msvcrt.lib`, `ucrt.lib`, `vcruntime.lib`). No Windows SDK/MSVC libraries on Delvargo; no passwordless sudo to install them. |
| Extra: `--target macos-arm64` | NO (link fails) | Host `ld` rejects Mach-O (`unrecognised emulation mode: llvm`); no macOS SDK. |
| Extra: `--target linux-arm64` | NO (link fails) | No aarch64 glibc sysroot; Blood says to set `BLOOD_CC` to a wrapper with `--sysroot`. |

Consequences (honest, no faking):

- Local build + smoke + fixtures are **linux-x64** (native host). That binary is
  attached to releases v0.1.0 (Blood 0.0.26) and v0.1.1 (Blood 0.0.29).
- Windows is marked **experimental / build pending** in README. No Windows binary
  is claimed unless it actually builds and smokes on a Windows runner.
- macOS arm64 / Linux arm64: attempt native-runner CI builds (GitHub Actions with
  Blood 0.0.29 archives from `anomalyco/blood` releases: `macos-arm64`,
  `linux-arm64`, `windows-x86_64` all exist). Attach a target's binary **only**
  if the workflow actually builds and smokes it; otherwise README/release say
  source-build pending. Never fake a binary.
- **Post-spike CI outcome (verified):** `.github/workflows/build.yml` built all four
  targets natively on Blood 0.0.26 (v0.1.0) and again on Blood 0.0.29 (v0.1.1), and
  ran `blood check`, `blood test` and the 45-check `tests/run_proof.sh` fixture gate
  on each: `ubuntu-latest` (linux-x64), `ubuntu-24.04-arm` (linux-arm64),
  `macos-15` (macos-arm64) and `windows-latest` (windows-x64.exe) all succeeded.
  The local Linux-host cross-build attempts above still stand as the recorded spike
  result; release binaries come from native runners, and v0.1.1 ships all four +
  `SHA256SUMS`.

---

## 4. Other design decisions

- **Read-only**: only `Fs.read`, `Fs.stat`, `Fs.list`, `Fs.exists` are used. No
  process execution, no registry/FFI, no environment writes.
- **No network**: no network modules imported; nothing in the binary opens a socket.
- **Never print sensitive contents**: marker files are only stat'ed (never opened);
  Local Storage is string-searched only for key names + a 13-digit epoch-ms
  timestamp near the marker, never values; Sift cache is only counted; log lines
  are matched only for the fixed `[umber-finch] worker forked` string and date
  ranges. `fcache` decoding prints only switch-on/off + timestamp.
- **Local Storage**: spec asks for string search (not full LevelDB/snappy decode).
  We scan `Local Storage/leveldb/*` files as raw bytes for
  `cai_glistening_summit.next` / `.last`. Timestamp is reported only when a
  plausible 13-digit epoch-ms value (1.7e12..1.9e12) sits within 64 bytes after
  the marker; otherwise "timestamp not readable". `.log`/`.ldb` files that are
  snappy-compressed may hide keys — documented limitation; file mtime is shown.
- **Sift**: recursively scans Claude `Cache` (including `Cache/Cache_Data` and
  `Partitions/*/Cache`) counting byte occurrences of `s-cdn.anthropic.com` and
  `Sift`; reports counts + files/bytes scanned only.
- **Log coverage**: based on in-content dates so it is deterministic across
  checkouts. No logs / dates not spanning 2026-12-15..2026-12-27 => INCONCLUSIVE
  (exit 2 if no trace found).
- **Exit precedence**: traces (0) > inconclusive/no-trace (2) > clean (1).
- **JSON**: hand-written serializer with proper escaping (no external deps);
  `--json` suppresses human text.
- **Verbose**: adds candidate path list, every file hashed/scanned, layouts and
  version sources; obey same redaction rules.
- **License**: MIT. Prior art: LayoutXML/Umber-Finch-check (credited in README).
