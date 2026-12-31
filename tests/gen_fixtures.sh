#!/usr/bin/env bash
# Generates deterministic synthetic fixture trees under tests/fixtures for
# macOS, Windows and Linux Claude Desktop layouts. Run from anywhere:
#   bash tests/gen_fixtures.sh
set -euo pipefail
cd "$(dirname "$0")/.."
FIX=tests/fixtures
rm -rf "$FIX"
mkdir -p "$FIX"

SECRET='{"account_hash":"FIXTURE_SECRET_ACCOUNT_HASH_DO_NOT_PRINT","device_token":"FIXTURE_SECRET_TOKEN_DO_NOT_PRINT","ts":1797000000000}'
MANIFEST='{"name":"com.anthropic.claude_browser_extension","description":"fixture manifest","path":"/tmp/finchscan-fixture-host","type":"stdio","allowed_origins":["chrome-extension://fixture/"]}'

CLEAN_ASAR='{"name":"Claude","version":"20.10192.1","main":"index.js"}'
CLEAN_ION='web bundle clean fixture; no summit strings'
AFF_ASAR='{"name":"Claude","version":"20.3155.1","main":"index.js"}'
AFF_ION='web bundle fixture clean; no summit strings'
D_ASAR='{"name":"Claude","version":"20.3155.2","loader":"umber-finch.bin","header":"umber-finch.bin"}'
D_ION='cai_glistening_summit SendBrowserReport device_check_token'
CACHE_CONTENT='junk https://s-cdn.anthropic.com/images/abc?title=FIXTURE_SECRET_CHAT_TITLE&uid=FIXTURE_SECRET_ACCOUNT sift Sift script Sift'
STORE_CONTENT='pre cai_glistening_summit.next 1797000000000 FIXTURE_SECRET_VALUE_NEXT post cai_glistening_summit.last 1797003600000 FIXTURE_SECRET_VALUE_LAST end'

write_logs_clean() {
  local dest="$1"
  mkdir -p "$(dirname "$dest")"
  cat > "$dest" <<'LOG'
2026-12-10 09:00:00 [info] [main] Claude Desktop starting appVersion: 20.10192.1
2026-12-20 09:00:00 [info] [main] other helper worker forked
2026-12-31 09:00:00 [info] [main] heartbeat
LOG
}

write_logs_ran() {
  local dest="$1"
  mkdir -p "$(dirname "$dest")"
  cat > "$dest" <<'LOG'
2026-12-10 09:00:00 [info] [main] Claude Desktop starting appVersion: 20.3155.1
2026-12-20 10:00:00 [info] [umber-finch] worker forked
2026-12-31 09:00:00 [info] [main] heartbeat
LOG
}

write_bin() {
  local dest="$1"
  mkdir -p "$(dirname "$dest")"
  awk 'BEGIN { for (i = 0; i < 2500; i++) print "FINCHSCAN-FIXTURE-UMBER-FINCH-BIN-v1" }' > "$dest"
}

write_fcache() {
  local dest="$1"
  mkdir -p "$(dirname "$dest")"
  printf '%s' '{"timestamp":1797000000000,"features":{"4002574122":{"on":true}}}' \
    | gzip -n -c > "$dest.gz"
  { printf 'CLF\003\000\232\267\342'; cat "$dest.gz"; } > "$dest"
  rm -f "$dest.gz"
}

write_plist() {
  local dest="$1" ver="$2"
  mkdir -p "$(dirname "$dest")"
  cat > "$dest" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleShortVersionString</key>
  <string>$ver</string>
  <key>CFBundleName</key>
  <string>Claude</string>
</dict>
</plist>
PLIST
}

# ---------- macOS ----------
for scenario in clean started ran asars manifest; do
  root="$FIX/macos/$scenario"
  res="$root/Applications/Claude.app/Contents/Resources"
  data="$root/Library/Application Support/Claude"
  logs="$root/Library/Logs/Claude"
  manifest_dir="$root/Library/Application Support/Google/Chrome/NativeMessagingHosts"
  case "$scenario" in
    clean)
      write_plist "$root/Applications/Claude.app/Contents/Info.plist" 20.10192.1
      mkdir -p "$res" "$data"
      printf '%s\n' "$CLEAN_ASAR" > "$res/app.asar"
      printf '%s\n' "$CLEAN_ION" > "$res/ion-dist.asar"
      write_logs_clean "$logs/main.log"
      ;;
    started)
      write_plist "$root/Applications/Claude.app/Contents/Info.plist" 20.3155.1
      mkdir -p "$res" "$data"
      printf '%s\n' "$AFF_ASAR" > "$res/app.asar"
      printf '%s\n' "$AFF_ION" > "$res/ion-dist.asar"
      write_bin "$res/umber-finch.bin"
      printf '%s\n' "$SECRET" > "$data/umber-finch.json"
      write_logs_clean "$logs/main.log"
      ;;
    ran)
      write_plist "$root/Applications/Claude.app/Contents/Info.plist" 20.3155.1
      mkdir -p "$res" "$data"
      printf '%s\n' "$AFF_ASAR" > "$res/app.asar"
      printf '%s\n' "$AFF_ION" > "$res/ion-dist.asar"
      printf '%s\n' "$SECRET" > "$data/umber-finch.json"
      printf '%s\n' "$SECRET" > "$data/umber-finch-3.json"
      write_logs_ran "$logs/main.log"
      write_fcache "$data/fcache"
      ;;
    asars)
      write_plist "$root/Applications/Claude.app/Contents/Info.plist" 20.3155.2
      mkdir -p "$res" "$data/Local Storage/leveldb" "$data/Cache/Cache_Data"
      printf '%s\n' "$D_ASAR" > "$res/app.asar"
      printf '%s\n' "$D_ION" > "$res/ion-dist.asar"
      printf '%s\n' "$STORE_CONTENT" > "$data/Local Storage/leveldb/000003.log"
      printf '%s\n' "$CACHE_CONTENT" > "$data/Cache/Cache_Data/data_0"
      write_logs_clean "$logs/main.log"
      ;;
    manifest)
      mkdir -p "$manifest_dir"
      printf '%s\n' "$MANIFEST" > "$manifest_dir/com.anthropic.claude_browser_extension.json"
      ;;
  esac
done

# ---------- Windows ----------
for scenario in clean started ran asars manifest; do
  root="$FIX/windows/$scenario"
  data="$root/AppData/Roaming/Claude"
  logs="$data/logs"
  localdata="$root/AppData/Local/Claude-Data"
  case "$scenario" in
    clean)
      res="$root/AppData/Local/AnthropicClaude/app-20.10192.1/resources"
      mkdir -p "$res" "$data" "$localdata"
      printf '%s\n' "$CLEAN_ASAR" > "$res/app.asar"
      printf '%s\n' "$CLEAN_ION" > "$res/ion-dist.asar"
      write_logs_clean "$logs/main.log"
      ;;
    started)
      res="$root/AppData/Local/AnthropicClaude/app-20.3155.1/resources"
      mkdir -p "$res" "$data" "$localdata"
      printf '%s\n' "$AFF_ASAR" > "$res/app.asar"
      printf '%s\n' "$AFF_ION" > "$res/ion-dist.asar"
      write_bin "$res/umber-finch.bin"
      printf '%s\n' "$SECRET" > "$data/umber-finch.json"
      write_logs_clean "$logs/main.log"
      ;;
    ran)
      res="$root/AppData/Local/AnthropicClaude/app-20.3155.1/resources"
      mkdir -p "$res" "$data" "$localdata"
      printf '%s\n' "$AFF_ASAR" > "$res/app.asar"
      printf '%s\n' "$AFF_ION" > "$res/ion-dist.asar"
      printf '%s\n' "$SECRET" > "$data/umber-finch.json"
      printf '%s\n' "$SECRET" > "$data/umber-finch-3.json"
      write_logs_ran "$logs/main.log"
      write_fcache "$data/fcache"
      ;;
    asars)
      res="$root/AppData/Local/AnthropicClaude/app-20.3155.2/resources"
      mkdir -p "$res" "$data/Local Storage/leveldb" "$data/Cache/Cache_Data" "$localdata"
      printf '%s\n' "$D_ASAR" > "$res/app.asar"
      printf '%s\n' "$D_ION" > "$res/ion-dist.asar"
      printf '%s\n' "$STORE_CONTENT" > "$data/Local Storage/leveldb/000003.log"
      printf '%s\n' "$CACHE_CONTENT" > "$data/Cache/Cache_Data/data_0"
      write_logs_clean "$logs/main.log"
      ;;
    manifest)
      mkdir -p "$data/ChromeNativeHost"
      printf '%s\n' "$MANIFEST" > "$data/ChromeNativeHost/com.anthropic.claude_browser_extension.json"
      ;;
  esac
done

# ---------- Linux ----------
for scenario in clean started ran asars manifest; do
  root="$FIX/linux/$scenario"
  data="$root/.config/Claude"
  logs="$data/logs"
  manifest_dir="$root/.config/google-chrome/NativeMessagingHosts"
  case "$scenario" in
    clean)
      res="$root/.local/share/claude-desktop/resources"
      mkdir -p "$res" "$data"
      printf '{"name":"claude-desktop","version":"20.10192.1"}\n' > "$res/package.json"
      printf '%s\n' "$CLEAN_ASAR" > "$res/app.asar"
      printf '%s\n' "$CLEAN_ION" > "$res/ion-dist.asar"
      write_logs_clean "$logs/main.log"
      ;;
    started)
      res="$root/.local/share/claude-desktop/resources"
      mkdir -p "$res" "$data"
      printf '{"name":"claude-desktop","version":"20.3155.1"}\n' > "$res/package.json"
      printf '%s\n' "$AFF_ASAR" > "$res/app.asar"
      printf '%s\n' "$AFF_ION" > "$res/ion-dist.asar"
      write_bin "$res/umber-finch.bin"
      printf '%s\n' "$SECRET" > "$data/umber-finch.json"
      write_logs_clean "$logs/main.log"
      ;;
    ran)
      res="$root/.local/share/claude-desktop/resources"
      mkdir -p "$res" "$data"
      printf '{"name":"claude-desktop","version":"20.3155.1"}\n' > "$res/package.json"
      printf '%s\n' "$AFF_ASAR" > "$res/app.asar"
      printf '%s\n' "$AFF_ION" > "$res/ion-dist.asar"
      printf '%s\n' "$SECRET" > "$data/umber-finch.json"
      printf '%s\n' "$SECRET" > "$data/umber-finch-3.json"
      write_logs_ran "$logs/main.log"
      write_fcache "$data/fcache"
      ;;
    asars)
      res="$root/.local/share/claude-desktop/resources"
      mkdir -p "$res" "$data/Local Storage/leveldb" "$data/Cache/Cache_Data"
      printf '{"name":"claude-desktop","version":"20.3155.2"}\n' > "$res/package.json"
      printf '%s\n' "$D_ASAR" > "$res/app.asar"
      printf '%s\n' "$D_ION" > "$res/ion-dist.asar"
      printf '%s\n' "$STORE_CONTENT" > "$data/Local Storage/leveldb/000003.log"
      printf '%s\n' "$CACHE_CONTENT" > "$data/Cache/Cache_Data/data_0"
      write_logs_clean "$logs/main.log"
      ;;
    manifest)
      mkdir -p "$manifest_dir"
      printf '%s\n' "$MANIFEST" > "$manifest_dir/com.anthropic.claude_browser_extension.json"
      ;;
  esac
done

# ---------- nologs (clean tree, but no logs => INCONCLUSIVE, exit 2) ----------
for layout in macos windows linux; do
  cp -r "$FIX/$layout/clean" "$FIX/$layout/nologs"
done
rm -rf "$FIX/macos/nologs/Library/Logs"
rm -rf "$FIX/windows/nologs/AppData/Roaming/Claude/logs"
rm -rf "$FIX/linux/nologs/.config/Claude/logs"

echo "fixtures generated under $FIX"
