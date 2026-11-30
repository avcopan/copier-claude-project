#!/bin/sh
# Clone the code repositories listed in repos.txt into the code directory.
#
#   pixi run bootstrap   clone any repos that are missing
#   pixi run status      show the state of each repo (never clones or fetches)
#
# The code directory is ~/code/<project>, where <project> is the name of this project
# directory (e.g. ~/proj/sm -> ~/code/sm). CODE_DIR overrides it.
# {user} in a URL (also in upstream=) is replaced by GITHUB_USER, so each person
# clones their own fork; GITHUB_USER falls back to `git config github.user`.
# CODE_DIR and GITHUB_USER are read from the environment, else from local.env
# (gitignored; see local.env.example).
# A line's optional upstream=<url> field adds an `upstream` remote (for forks); it
# is skipped when it resolves to the same URL as the repo itself.
# Existing clones are never modified (no pull, reset, or delete), except that a
# missing `upstream` remote is added; an existing one is never changed.
set -eu

project_dir=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
manifest="$project_dir/repos.txt"
local_env="$project_dir/local.env"

# Read CODE_DIR and GITHUB_USER from local.env, unless set in the environment.
# Only plain KEY=VALUE lines are read (optionally quoted); nothing is evaluated.
env_code_dir=${CODE_DIR-}
env_github_user=${GITHUB_USER-}
file_code_dir=
file_github_user=
if [ -f "$local_env" ]; then
    while IFS= read -r line || [ -n "$line" ]; do
        case $line in "" | "#"*) continue ;; esac
        key=${line%%=*}
        value=${line#*=}
        case $value in
            \"*\") value=${value#\"} value=${value%\"} ;;
            \'*\') value=${value#\'} value=${value%\'} ;;
        esac
        case $key in
            CODE_DIR) file_code_dir=$value ;;
            GITHUB_USER) file_github_user=$value ;;
            *) printf 'warning: local.env: unknown setting %s (ignored)\n' "$key" >&2 ;;
        esac
    done <"$local_env"
fi
github_user=${env_github_user:-$file_github_user}
[ -n "$github_user" ] || github_user=$(git config github.user 2>/dev/null) || github_user=

default_code_dir="$HOME/code/$(basename -- "$project_dir")"
code_dir=${env_code_dir:-${file_code_dir:-$default_code_dir}}
case $code_dir in
    "~"/*) code_dir="$HOME/${code_dir#"~/"}" ;;
    "~") code_dir=$HOME ;;
esac
code_dir=${code_dir%/}

mode=${1:-clone}
case $mode in
    clone | status) ;;
    *)
        echo "usage: $0 [status]" >&2
        exit 2
        ;;
esac

if [ "$mode" = status ]; then
    printf 'code directory: %s\n' "$code_dir"
    printf 'GITHUB_USER: %s\n' "${github_user:-(not set)}"
fi

# Give Claude Code access to a code directory other than the default one, in the
# machine-local .claude/settings.local.json (the shared settings.json has the default)
claude_local_settings() {
    settings="$project_dir/.claude/settings.local.json"
    tilde='~'
    case $code_dir in
        "$HOME"/*) rule="$tilde/${code_dir#"$HOME"/}" ;; # Claude Code expands ~ itself
        /*) rule="/$code_dir" ;; # Claude Code writes an absolute path as //path
        *) rule=$code_dir ;;
    esac
    snippet=$(
        cat <<EOF
{
  "permissions": {
    "additionalDirectories": [
      "$code_dir/"
    ],
    "allow": [
      "Read($rule/**)",
      "Edit($rule/**)"
    ]
  }
}
EOF
    )
    if [ ! -e "$settings" ]; then
        mkdir -p "$(dirname -- "$settings")"
        printf '%s\n' "$snippet" >"$settings"
        printf 'wrote    .claude/settings.local.json (Claude Code access to %s)\n' "$code_dir"
    elif ! grep -qF "\"$code_dir/\"" "$settings"; then
        printf 'note: .claude/settings.local.json exists; to give Claude Code access to %s, merge in:\n%s\n' \
            "$code_dir" "$snippet" >&2
    fi
}

[ "$mode" = clone ] && [ "$code_dir" != "$default_code_dir" ] && claude_local_settings

# Replace every {user} in $1 with $github_user
resolve() {
    s=$1
    r=
    while :; do
        case $s in
            *"{user}"*)
                r="$r${s%%"{user}"*}$github_user"
                s=${s#*"{user}"}
                ;;
            *) break ;;
        esac
    done
    printf '%s%s' "$r" "$s"
}

# Add the `upstream` remote to $dest if it is missing, and fetch it
add_upstream() {
    printf 'upstream %s <- %s\n' "$path" "$upstream"
    git -C "$dest" remote add upstream "$upstream" &&
        git -C "$dest" fetch upstream </dev/null
}

failed=0
while read -r path url rest; do
    case $path in "" | "#"*) continue ;; esac
    dest="$code_dir/$path"

    # Optional fields: a bare branch name and/or upstream=<url>, in any order
    branch=
    upstream=
    set -f
    # shellcheck disable=SC2086  # split the optional fields on whitespace
    set -- $rest
    set +f
    for field; do
        case $field in
            upstream=*) upstream=${field#upstream=} ;;
            *=*) printf 'warning: %s: unknown field %s (ignored)\n' "$path" "$field" >&2 ;;
            *)
                if [ -z "$branch" ]; then
                    branch=$field
                else
                    printf 'warning: %s: extra field %s (ignored)\n' "$path" "$field" >&2
                fi
                ;;
        esac
    done

    # Resolve {user}, never falling back to someone else's fork
    case "$url $upstream" in
        *"{user}"*)
            if [ -z "$github_user" ]; then
                printf 'error: %s: repos.txt uses {user}, but GITHUB_USER is not set;\n' "$path" >&2
                printf '  copy local.env.example to local.env and set GITHUB_USER (or run git config --global github.user <name>)\n' >&2
                failed=1
                continue
            fi
            url=$(resolve "$url")
            upstream=$(resolve "$upstream")
            ;;
    esac
    [ "$upstream" = "$url" ] && upstream=

    current_origin=
    current_upstream=
    if [ -d "$dest/.git" ]; then
        current_origin=$(git -C "$dest" remote get-url origin 2>/dev/null) || current_origin=
        current_upstream=$(git -C "$dest" remote get-url upstream 2>/dev/null) || current_upstream=
    fi

    if [ "$mode" = status ]; then
        if [ -d "$dest/.git" ]; then
            printf '== %s (%s)\n' "$path" "$(git -C "$dest" describe --tags --always 2>/dev/null || echo '?')"
            git -C "$dest" status --short --branch
            if [ "$current_origin" != "$url" ]; then
                printf 'origin: %s (DIFFERS from repos.txt: %s)\n' "${current_origin:-(none)}" "$url"
            fi
            if [ -n "$upstream" ]; then
                if [ -z "$current_upstream" ]; then
                    printf 'upstream: %s (MISSING, run pixi run bootstrap)\n' "$upstream"
                elif [ "$current_upstream" != "$upstream" ]; then
                    printf 'upstream: %s (DIFFERS from repos.txt: %s)\n' "$current_upstream" "$upstream"
                else
                    printf 'upstream: %s\n' "$upstream"
                fi
            fi
        else
            printf '== %s: MISSING (run pixi run bootstrap)\n' "$path"
        fi
        continue
    fi

    if [ -d "$dest/.git" ]; then
        printf 'present  %s\n' "$path"
        if [ "$current_origin" != "$url" ]; then
            printf 'warning: %s: origin remote %s differs from repos.txt (%s); left unchanged\n' \
                "$path" "${current_origin:-(none)}" "$url" >&2
        fi
        if [ -n "$upstream" ]; then
            if [ -z "$current_upstream" ]; then
                add_upstream || failed=1
            elif [ "$current_upstream" != "$upstream" ]; then
                printf 'warning: %s: upstream remote %s differs from repos.txt (%s); left unchanged\n' \
                    "$path" "$current_upstream" "$upstream" >&2
            fi
        fi
        continue
    fi

    printf 'cloning  %s <- %s\n' "$path" "$url"
    mkdir -p "$(dirname -- "$dest")"
    if [ -n "$branch" ]; then
        git clone --branch "$branch" -- "$url" "$dest" </dev/null || { failed=1; continue; }
    else
        git clone -- "$url" "$dest" </dev/null || { failed=1; continue; }
    fi
    if [ -n "$upstream" ]; then
        add_upstream || failed=1
    fi
done <"$manifest"

[ "$failed" -eq 0 ] || {
    echo "one or more repos could not be cloned or given an upstream remote" >&2
    exit 1
}
