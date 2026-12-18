#!/usr/bin/env bash
set -u
log(){ echo "[$(date -Iseconds)] $*"; }
docker info >/dev/null 2>&1 || { log "ERROR: Docker unavailable; disable Protection mode"; exit 1; }
mkdir -p /data/provider
# Upstream commit this add-on release was tested with (sproft main, 2026-12-07, v1.2.5).
PINNED_SHA="c790dd5ef2d00e98d7e19a5a810f01f47c8178d6"
PATCH_FILE="${PATCH_FILE:-/patches/fast-skip.patch}"
FAST_SKIP=$(jq -r 'if .fast_skip == false then "false" else "true" end' /data/options.json 2>/dev/null || echo true)
patch_id(){
  if [ "$FAST_SKIP" = "true" ]; then sha256sum "$PATCH_FILE" | cut -c1-16; else echo off; fi
}
AUTO_UPDATE=$(jq -r 'if .auto_update == false then "false" else "true" end' /data/options.json 2>/dev/null || echo true)
get_upstream_sha(){
  curl -fsSL --connect-timeout 10 --max-time 30 -H 'Accept: application/vnd.github+json' \
    https://api.github.com/repos/sproft/ytmusic-free-provider/commits/main | jq -er '.sha | select(test("^[a-f0-9]{40}$"))'
}
fetch_provider(){
  local sha="${1:-}" temp folder
  if [ -z "$sha" ]; then sha=$(get_upstream_sha) || { log "Unable to resolve upstream revision"; return 1; }; fi
  temp=$(mktemp -d) || return 1
  if ! curl -fsSL --connect-timeout 15 --max-time 180 \
    "https://github.com/sproft/ytmusic-free-provider/archive/${sha}.tar.gz" -o "$temp/source.tar.gz" ||
     ! tar -xzf "$temp/source.tar.gz" -C "$temp"; then
    rm -rf "$temp"; log "Download failed"; return 1
  fi
  folder="$temp/ytmusic-free-provider-$sha/ytmusic_free"
  if [ ! -f "$folder/manifest.json" ]; then
    rm -rf "$temp"; log "Provider manifest missing"; return 1
  fi
  if [ "$FAST_SKIP" = "true" ]; then
    # Dry run first, so a patch that no longer fits leaves the source untouched.
    if patch -p1 -f --dry-run -d "${folder%/ytmusic_free}" < "$PATCH_FILE" >/dev/null 2>&1 &&
       patch -p1 -f -d "${folder%/ytmusic_free}" < "$PATCH_FILE" >/dev/null; then
      log "Fast-skip patch applied"
    else
      log "WARNING: fast-skip patch does not fit revision $sha; using unmodified upstream code"
    fi
  fi
  rm -rf /data/provider/ytmusic_free.new
  cp -a "$folder" /data/provider/ytmusic_free.new || { rm -rf "$temp"; return 1; }
  rm -rf /data/provider/ytmusic_free
  mv /data/provider/ytmusic_free.new /data/provider/ytmusic_free
  printf '%s\n' "$sha" > /data/provider/upstream.sha
  patch_id > /data/provider/patch.id
  rm -rf "$temp"
  log "Cached upstream revision: $sha"
}
# Refetch when the pinned revision or the patch changed (e.g. add-on update).
# With auto_update on, keep the newer cached revision instead of going back.
refresh_cache(){
  local cached target
  cached=$(cat /data/provider/upstream.sha 2>/dev/null || true)
  target="$PINNED_SHA"
  if [ "$AUTO_UPDATE" = "true" ] && [ -n "$cached" ]; then target="$cached"; fi
  if [ -f /data/provider/ytmusic_free/manifest.json ] && [ "$cached" = "$target" ] &&
     [ "$(cat /data/provider/patch.id 2>/dev/null || true)" = "$(patch_id)" ]; then
    return 0
  fi
  fetch_provider "$target" && return 0
  [ -f /data/provider/ytmusic_free/manifest.json ] && log "Keeping the cached provider"
}
find_ma(){
  docker ps --format '{{.Names}}' | grep -E '^(app_|addon_).*music_assistant(_beta|_nightly|_dev)?$' | head -n1 || true
}
install(){
  local ma="$1" dst
  dst=$(docker exec "$ma" sh -c 'for p in /app/venv/lib/python*/site-packages/music_assistant/providers; do if [ -d "$p" ]; then printf "%s" "$p"; exit 0; fi; done; exit 1' 2>/dev/null) || { log "Provider directory not found"; return 1; }
  refresh_cache || return 1
  docker exec "$ma" rm -rf "$dst/ytmusic_free" 2>/dev/null || true
  docker cp /data/provider/ytmusic_free "$ma:$dst/" || return 1
  log "Provider installed in $ma"
  docker restart "$ma" >/dev/null && log "Music Assistant restarted"
}
last=""
next_check=0
log "Starting YouTube Music Free watcher (auto_update=$AUTO_UPDATE, fast_skip=$FAST_SKIP)"
while true; do
  ma=$(find_ma)
  if [ -n "$ma" ]; then
    current=$(docker inspect --format '{{.Id}}' "$ma" 2>/dev/null || true)
    if [ "$AUTO_UPDATE" = "true" ] && [ "$(date +%s)" -ge "$next_check" ]; then
      next_check=$(( $(date +%s) + 86400 ))
      upstream=$(get_upstream_sha) || { log "Upstream check failed; retry in 24h"; upstream=""; }
      cached=$(cat /data/provider/upstream.sha 2>/dev/null || true)
      if [ -n "$upstream" ] && [ "$upstream" != "$cached" ]; then
        log "Upstream changed: ${cached:-unknown} -> $upstream"
        if fetch_provider "$upstream"; then
          last=""
        fi
      fi
    fi
    if [ -n "$current" ] && [ "$current" != "$last" ]; then
      if install "$ma"; then last="$current"; fi
    fi
  else
    last=""
  fi
  sleep 15
done
