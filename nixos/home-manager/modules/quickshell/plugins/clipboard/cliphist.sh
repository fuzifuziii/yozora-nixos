#!/usr/bin/env bash
set -euo pipefail
umask 077

action=${1:-}
id=${2:-}
kind=${3:-}
scope=${4:-history}
pin_db="${XDG_STATE_HOME:-$HOME/.local/state}/cliphist/fuzi-pins/db"

pinned_cliphist() {
  # The session's cliphist config must not redirect or trim the pin archive.
  cliphist -config-path /dev/null -db-path "$pin_db" "$@"
}

read_list() {
  local output
  if output=$("$@" list 2>&1); then
    printf '%s' "$output"
  elif [[ $output == 'opening db: please store something first' ]]; then
    return 0
  else
    printf '%s\n' "$output" >&2
    return 1
  fi
}

fingerprint() {
  local hash
  hash=$("$@" 2>/dev/null | sha256sum) || return 1
  printf '%s' "${hash%% *}"
}

list_entries() {
  local history pins= options width=100 option value token line label hash
  history=$(read_list cliphist)
  if [[ -f $pin_db ]]; then
    options=$(cliphist version 2>&1)
    while IFS=$'\t' read -r option value; do
      if [[ $option == preview-width && $value =~ ^[0-9]+$ ]]; then width=$value; fi
    done <<< "$options"
    pins=$(read_list pinned_cliphist -preview-width "$width")
  fi

  # Avoid decoding pinned images on every poll when neither list has changed.
  token=$(printf '%s\n\n%s' "$pins" "$history" | sha256sum)
  token=${token%% *}
  if [[ $token == "$1" ]]; then return 0; fi
  printf '%s\n' "$token"

  local -A pin_labels=() pin_hashes=()
  while IFS= read -r line; do
    if [[ -z $line ]]; then continue; fi
    printf 'p\t%s\n' "$line"
    pin_labels["x:${line#*$'\t'}"]=1
    if hash=$(fingerprint pinned_cliphist decode "${line%%$'\t'*}"); then
      pin_hashes[$hash]=1
    fi
  done <<< "$pins"

  # IDs change when cliphist records a duplicate. Compare original bytes, not
  # IDs or abbreviated labels, so distinct entries with the same preview stay.
  while IFS= read -r line; do
    if [[ -z $line ]]; then continue; fi
    label=${line#*$'\t'}
    if [[ -n ${pin_labels["x:$label"]:-} ]] &&
        hash=$(fingerprint cliphist decode "${line%%$'\t'*}") && [[ -n ${pin_hashes[$hash]:-} ]]; then
      continue
    fi
    printf 'h\t%s\n' "$line"
  done <<< "$history"
}

case "$action" in
  list) list_entries "$id"; exit ;;
  wipe) exec cliphist wipe ;;
  copy|open|preview|delete|pin|unpin) [[ $id =~ ^[0-9]+$ ]] || exit 2 ;;
  *) exit 2 ;;
esac

case "$scope" in
  history) entry_store=cliphist ;;
  pin) entry_store=pinned_cliphist ;;
  *) exit 2 ;;
esac

if [[ $action == delete ]]; then
  [[ $scope == history ]] || exit 2
  printf '%s\n' "$id" | cliphist delete
  exit
fi

# Decode first: a deleted/invalid entry must not replace the current clipboard
# with an empty selection. Payloads never become shell arguments or history files.
tmp=$(mktemp -d -- "${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/fuzi-cliphist.XXXXXXXX")
payload="$tmp/item"
trap 'rm -f -- "$payload"; rmdir -- "$tmp"' EXIT
"$entry_store" decode "$id" > "$payload"
[[ -s $payload ]]

case "$action" in
  pin)
    [[ $scope == history ]] || exit 2
    CLIPBOARD_STATE=data pinned_cliphist -min-store-length 0 \
      -max-items 18446744073709551615 -max-dedupe-search 18446744073709551615 store < "$payload"
    exit
    ;;
  unpin)
    [[ $scope == pin ]] || exit 2
    CLIPBOARD_STATE=data cliphist store < "$payload"
    # cliphist can silently skip a store under the user's retention rules.
    # Drop the archive copy only after checking the restored history entry.
    latest=$(cliphist list)
    latest=${latest%%$'\t'*}
    [[ $latest =~ ^[0-9]+$ ]]
    cliphist decode "$latest" | cmp -s -- "$payload" -
    printf '%s\n' "$id" | pinned_cliphist delete
    exit
    ;;
esac

mime=$(xdg-mime query filetype "$payload" 2>/dev/null) || mime=

case "$action" in
  copy)
    if [[ $mime == image/* ]]; then
      wl-copy --type "$mime" < "$payload"
    elif [[ $kind == text || $kind == file || $mime == text/* ]]; then
      wl-copy --type text/plain < "$payload"
    else
      wl-copy < "$payload"
    fi
    ;;
  preview)
    if [[ $mime == image/* ]]; then
      # Large payloads can still be copied or opened without inflating the UI.
      [[ $(wc -c < "$payload") -le $((16 * 1024 * 1024)) ]] || exit 0
      printf 'data:%s;base64,' "$mime"
      base64 -w0 "$payload"
    elif [[ $kind == text || $kind == file || $mime == text/* ]]; then
      printf 'text/plain\n'
      head -c 65536 "$payload"
    fi
    ;;
  open)
    if [[ $kind == file ]]; then
      opened=false
      while IFS= read -r uri || [[ -n $uri ]]; do
        uri=${uri%$'\r'}
        case "$uri" in
          file:///*|file://localhost/*) xdg-open "$uri" && opened=true ;;
        esac
      done < "$payload"
      if $opened; then exit; fi
    fi

    suffix=
    case "$mime" in
      image/jpeg) suffix=.jpg ;;
      image/svg+xml) suffix=.svg ;;
      image/*) suffix=.${mime#image/} ;;
      *) if [[ $kind == text || $kind == file ]]; then suffix=.txt; fi ;;
    esac
    if [[ $suffix =~ ^\.[[:alnum:]]+$ ]]; then
      mv -- "$payload" "$payload$suffix"
      payload+=$suffix
    fi
    # A desktop viewer may read the file after xdg-open returns. Keep this
    # explicit export in the session's private runtime directory.
    xdg-open "$payload"
    trap - EXIT
    ;;
esac
