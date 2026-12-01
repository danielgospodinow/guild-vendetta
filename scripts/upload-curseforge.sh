#!/usr/bin/env bash
# Uploads a release zip to CurseForge: upload-curseforge.sh <zip> <changelog.md>
# Needs CF_API_KEY (CurseForge author API token) and CF_PROJECT_ID.
set -euo pipefail
zip=$1 changelog=$2
root=$(dirname "$0")/..
api=${CF_API:-https://wow.curseforge.com/api} # overridable for testing
forever=88568 # CurseForge's gameVersionTypeID for WoW: Forever

version=$(tr -d '[:space:]' < "$root/VERSION")
interface=$(sed -n 's/^## Interface: *\([0-9]*\).*/\1/p' "$root/addon/GuildVendetta/GuildVendetta.toc")
game="$((interface / 10000)).$((interface / 100 % 100)).$((interface % 100))" # 16001 -> 1.60.1

versions=$(curl -sS --fail-with-body --retry 3 -H "X-Api-Token: $CF_API_KEY" "$api/game/wow/versions") \
  || { echo "Could not list CurseForge game versions: $versions" >&2; exit 1; }
# Exact match, else the newest Forever version: CurseForge can lag behind a game patch.
match=$(jq -ce --arg v "$game" --argjson t "$forever" \
  'map(select(.gameVersionTypeID == $t)) | (map(select(.name == $v))[0] // max_by(.id)) | select(.) | {id, name}' <<< "$versions") \
  || { echo "CurseForge lists no WoW: Forever game version" >&2; exit 1; }
name=$(jq -r .name <<< "$match")
[[ $name == "$game" ]] || echo "WARNING: CurseForge doesn't list $game; using $name" >&2

# No retry here: a retried upload could publish the file twice.
result=$(jq -n --arg n "$version" --rawfile c "$changelog" --argjson g "$(jq .id <<< "$match")" \
    '{displayName: $n, changelog: $c, changelogType: "markdown", gameVersions: [$g], releaseType: "release"}' |
  curl -sS --fail-with-body -H "X-Api-Token: $CF_API_KEY" -F "metadata=<-" -F "file=@$zip" \
    "$api/projects/$CF_PROJECT_ID/upload-file") \
  || { echo "CurseForge upload failed: $result" >&2; exit 1; }
# Redirects (e.g. to a login page) aren't errors to curl, so insist on a file id.
id=$(jq -er .id <<< "$result" 2>/dev/null) || { echo "Unexpected CurseForge response: $result" >&2; exit 1; }
echo "Uploaded $version for WoW: Forever $name (CurseForge file $id)"
