#!/usr/bin/env bash
# SPDX-FileCopyrightText: The vale-config Authors
# SPDX-License-Identifier: 0BSD

# Structural check of the release workflow: every tracked file the build step
# copies into Metio.zip must match an on.push.paths pattern, so changing it cuts
# a release, and releases must run one at a time without cancelling a running
# one. It reads the workflow file; it does not exercise GitHub's trigger or
# queueing behaviour. Runs under bash 3.2 and needs mikefarah yq.
set -u
# Patterns and paths are split on newlines and must never be expanded as globs.
set -f
IFS=$'\n'

workflow=${1:-.github/workflows/release.yml}
failed=0

fail() {
    echo "::error file=${workflow}::$1"
    failed=1
}

# Translates a GitHub filter glob into an anchored ERE: ** crosses /, * and ?
# do not.
glob_to_ere() {
    printf '%s' "$1" | sed -e 's/[.^$+(){}|[\]/\\&/g' \
        -e 's/\*\*/@DOUBLESTAR@/g' \
        -e 's/\*/[^\/]*/g' \
        -e 's/?/[^\/]/g' \
        -e 's/@DOUBLESTAR@/.*/g' \
        -e 's/^/^/' -e 's/$/$/'
}

patterns=$(yq -r '.on.push.paths[]?' "$workflow")
if [ -z "$patterns" ]; then
    fail "on.push.paths is empty"
fi
if printf '%s\n' "$patterns" | grep -q '^!'; then
    fail "on.push.paths holds a negated pattern, which this check does not model"
fi

script=$(yq -r '.jobs[].steps[]? | select(.name == "Build complete package") | .run' "$workflow")
sources=$(printf '%s\n' "$script" | awk '$1 == "cp" { for (i = 2; i < NF; i++) if ($i !~ /^-/) print $i }')
if [ -z "$sources" ]; then
    fail "the step 'Build complete package' has no cp line"
fi

for src in $sources; do
    if [ ! -e "$src" ]; then
        fail "cp source ${src} does not exist"
        continue
    fi
    for file in $(git ls-files -- "$src"); do
        matched=0
        for pattern in $patterns; do
            if printf '%s\n' "$file" | grep -Eq "$(glob_to_ere "$pattern")"; then
                matched=1
                break
            fi
        done
        if [ "$matched" -eq 0 ]; then
            fail "${file} goes into Metio.zip but no on.push.paths pattern matches it"
        fi
    done
done

group=$(yq -r '.concurrency.group // ""' "$workflow")
if [ -z "$group" ]; then
    fail "the workflow has no top-level concurrency group"
fi
cancel=$(yq -r '.concurrency["cancel-in-progress"] | tag + " " + (. | tostring)' "$workflow")
if [ "$cancel" != "!!bool false" ]; then
    fail "concurrency.cancel-in-progress must be false, so a running release is never cancelled"
fi

exit "$failed"
