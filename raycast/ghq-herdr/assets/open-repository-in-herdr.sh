#!/bin/zsh

emulate -L zsh
path+=(/opt/homebrew/bin /usr/local/bin /Applications/WezTerm.app/Contents/MacOS /usr/bin /bin)

fail() {
  print -ru2 -- "$*"
  exit 1
}

repository=${1:-}
[[ -n $repository ]] || fail "Select a repository folder."
command -v ghq >/dev/null || fail "ghq was not found. Install it with Homebrew."
herdr_bin=$(command -v herdr) || fail "Herdr was not found. Install it with Homebrew."

matches=$(ghq list --full-path) || fail "Unable to list ghq repositories."
repositories=("${(@f)matches}")
(( ${repositories[(Ie)$repository]} )) || fail "This directory is no longer listed by ghq."
[[ -d $repository ]] || fail "Repository directory is unavailable: ${repository:t}"
command -v wezterm >/dev/null || fail "WezTerm was not found. Install WezTerm and try again."
command -v jq >/dev/null || fail "jq was not found. Install it with Homebrew."

# Raycast always targets the default local session, even if started from a
# shell that has Herdr variables for another session.
unset HERDR_ENV HERDR_SESSION HERDR_SOCKET_PATH HERDR_WORKSPACE_ID HERDR_TAB_ID HERDR_PANE_ID
unset WEZTERM_UNIX_SOCKET WEZTERM_PANE

# Serialize launches so concurrent invocations cannot create duplicate workspaces.
lock_dir="$HOME/Library/Caches/ghq-herdr"
mkdir -p -- "$lock_dir" || fail "Could not prepare the Herdr launch lock."
lock_file="$lock_dir/launch.lock"
: >> "$lock_file" || fail "Could not prepare the Herdr launch lock."
zmodload zsh/system || fail "Could not load the Herdr launch lock."
zsystem flock -t 15 "$lock_file" || fail "Another Herdr launch is still in progress. Try again."

herdr_ready() {
  local response error_code
  if response=$("$herdr_bin" workspace list 2>&1); then
    return 0
  fi
  error_code=$(jq -r '.error.code // empty' <<< "$response" 2>/dev/null) || error_code=
  if [[ $error_code == protocol_mismatch ]]; then
    fail "Herdr client and server versions are incompatible. Existing workspaces were not stopped. Save your work and restart the Herdr server before trying again; stopping it ends pane processes."
  fi
  return 1
}

# Probe Herdr even when WezTerm is unavailable: a protocol mismatch cannot be
# repaired by opening another tab, and starting one would disrupt the user.
if herdr_ready && wezterm cli list >/dev/null 2>&1; then
  :
else
  # WezTerm can stay running for the lifetime of its GUI when launched cold.
  # Use HOME for Herdr's initial workspace before selecting the project.
  nohup wezterm start --new-tab --cwd "$HOME" -- "$herdr_bin" </dev/null >/dev/null 2>&1 &!
  for attempt in {1..40}; do
    if herdr_ready && wezterm cli list >/dev/null 2>&1; then
      break
    fi
    sleep 0.25
  done
  herdr_ready && wezterm cli list >/dev/null 2>&1 || fail "Herdr did not become ready in WezTerm. Check the WezTerm window and try again."
fi

snapshot=$("$herdr_bin" api snapshot) || fail "Could not read the Herdr session. Try again."
workspace_id=$(jq -r --arg repository "$repository" '
  .result.snapshot.panes
  | if type != "array" then error("missing Herdr panes") else . end
  | map(
      . as $pane
      | ([.cwd, .foreground_cwd] | map(. // "")) as $paths
      | if any($paths[]; . == $repository) then {id: $pane.workspace_id, rank: 0}
        elif any($paths[]; startswith($repository + "/")) then {id: $pane.workspace_id, rank: 1}
        else empty
        end
    )
  | sort_by(.rank) | .[0].id // empty
' <<< "$snapshot") || fail "Could not identify the Herdr workspace. Try again."

if [[ -n $workspace_id ]]; then
  "$herdr_bin" workspace focus "$workspace_id" >/dev/null ||
    fail "Could not focus the existing workspace. Try again."
elif ! "$herdr_bin" workspace create --cwd "$repository" --label "${repository:t}" --focus >/dev/null; then
  fail "Could not create a workspace. Check Herdr in WezTerm before retrying."
fi

open -a WezTerm || fail "The workspace is ready, but WezTerm could not be activated."
print -r -- "Opened ${repository:t} in Herdr."
