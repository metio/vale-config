#!/usr/bin/env bash
# SPDX-FileCopyrightText: The vale-config Authors
# SPDX-License-Identifier: 0BSD

# Regression test of the Metio rules and vocabulary: each case lints a fixture
# with the repository's own .vale.ini and compares vale's line output and exit
# code exactly, so it asserts which check fired, on what text and where, and
# that no other rule fired. Fixtures live in a scratch directory, never under
# styles/, so they neither ship nor reach the repository's own linters. Runs
# under bash 3.2 and needs vale on the PATH.
set -u

repo=$(cd "$(dirname "$0")/.." && pwd)
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
failed=0

# check <case> <expected exit> <expected output> < fixture
check() {
    cat >"${scratch}/$1.md"
    got=$(cd "$scratch" && vale --config="${repo}/.vale.ini" --output=line "$1.md")
    code=$?
    if [ "$got" != "$3" ] || [ "$code" -ne "$2" ]; then
        echo "::error::case $1: vale exited ${code} with"
        printf '%s\n' "$got"
        echo "::error::case $1: expected exit $2 with"
        printf '%s\n' "$3"
        failed=1
    fi
}

branding="reads as a product. They are independent projects; use neutral framing (e.g. 'related projects', 'integration with X')."
deprecated="is outdated — use the current name: 'stageset-controller' / 'jaas-controller' (no 'flux-' prefix), and 'Flux' (not 'Flux CD')."

check branding-near-misses 0 "" <<'MD'
# Near misses

Read the metio toolsmith guide.

Follow the metio wayfinding notes.

The metio stackable widgets compose.
MD

check deprecated-near-misses 0 "" <<'MD'
# Near misses

Serve it from the Flux CDN.

The FluxCDN mirror is down.
MD

check inclusive-near-misses 0 "" <<'MD'
# Near misses

Humankind has always built tools.

See the charts/helm directory and the docs/hello page.

The chairmanship rotates.

Superman hours are long.
MD

check branding-matches 1 "branding-matches.md:3:5:Metio.Branding:Don't brand the metio projects collectively — 'metio stack' ${branding}
branding-matches.md:3:25:Metio.Branding:Don't brand the metio projects collectively — 'metio stacks' ${branding}
branding-matches.md:5:3:Metio.Branding:Don't brand the metio projects collectively — 'metio toolchain' ${branding}
branding-matches.md:5:25:Metio.Branding:Don't brand the metio projects collectively — 'metio tool set' ${branding}
branding-matches.md:7:5:Metio.Branding:Don't brand the metio projects collectively — 'metio platforms' ${branding}
branding-matches.md:7:25:Metio.Branding:Don't brand the metio projects collectively — 'metio ecosystems' ${branding}
branding-matches.md:9:1:Metio.Branding:Don't brand the metio projects collectively — 'The metio way' ${branding}
branding-matches.md:9:19:Metio.Branding:Don't brand the metio projects collectively — 'the metio ways' ${branding}
branding-matches.md:11:5:Metio.Branding:Don't brand the metio projects collectively — 'metio families' ${branding}
branding-matches.md:11:28:Metio.Branding:Don't brand the metio projects collectively — 'metio platform' ${branding}
branding-matches.md:13:7:Metio.Branding:Don't brand the metio projects collectively — 'metio suite' ${branding}
branding-matches.md:13:30:Metio.Branding:Don't brand the metio projects collectively — 'metio tools' ${branding}" <<'MD'
# Matches

The metio stack and the metio stacks.

A metio toolchain and a metio tool set.

The metio platforms and metio ecosystems.

The metio way and the metio ways.

All metio families and the metio platform's docs.

The **metio suite** and the [metio tools](https://example.org).
MD

check deprecated-matches 1 "deprecated-matches.md:3:9:Metio.DeprecatedNames:'flux-stageset-controller' ${deprecated}
deprecated-matches.md:3:42:Metio.DeprecatedNames:'flux-jaas-controllers' ${deprecated}
deprecated-matches.md:5:1:Metio.DeprecatedNames:'Flux CD' ${deprecated}
deprecated-matches.md:5:13:Metio.DeprecatedNames:'FluxCD' ${deprecated}
deprecated-matches.md:7:5:Metio.DeprecatedNames:'Flux CDs' ${deprecated}
deprecated-matches.md:7:22:Metio.DeprecatedNames:'FluxCd' ${deprecated}" <<'MD'
# Matches

Install flux-stageset-controller and the flux-jaas-controllers.

Flux CD and FluxCD are old names.

Two Flux CDs and one FluxCd.
MD

check inclusive-matches 0 "inclusive-matches.md:3:13:Metio.Inclusive:Prefer the inclusive 'they' over 's/he'.
inclusive-matches.md:3:21:Metio.Inclusive:Prefer the inclusive 'they' over 'he/she'.
inclusive-matches.md:3:38:Metio.Inclusive:Prefer the inclusive 'they' over 'he or she'.
inclusive-matches.md:5:7:Metio.Inclusive:Prefer the inclusive 'their' over 'his/her'.
inclusive-matches.md:5:28:Metio.Inclusive:Prefer the inclusive 'primary/replica' over 'master/slave'.
inclusive-matches.md:5:45:Metio.Inclusive:Prefer the inclusive 'primary/replicas' over 'master/slaves'.
inclusive-matches.md:7:10:Metio.Inclusive:Prefer the inclusive 'person-hours' over 'man-hours'.
inclusive-matches.md:7:24:Metio.Inclusive:Prefer the inclusive 'humankind' over 'mankind'.
inclusive-matches.md:9:4:Metio.Inclusive:Prefer the inclusive 'allowlisted' over 'whitelisted'.
inclusive-matches.md:9:34:Metio.Inclusive:Prefer the inclusive 'allowlists' over 'whitelists'.
inclusive-matches.md:11:11:Metio.Inclusive:Prefer the inclusive 'denylisting' over 'blacklisting'.
inclusive-matches.md:11:41:Metio.Inclusive:Prefer the inclusive 'denylisted' over 'blacklisted'.
inclusive-matches.md:13:7:Metio.Inclusive:Prefer the inclusive 'allowlist' over 'whitelist'.
inclusive-matches.md:13:23:Metio.Inclusive:Prefer the inclusive 'denylist' over 'blacklist'." <<'MD'
# Matches

Ask whether s/he or he/she knows, or he or she knows.

Check his/her notes on the master/slave and master/slaves setups.

Book the man-hours for mankind.

We whitelisted one host, and the whitelists grow.

They kept blacklisting it, so it stayed blacklisted.

Add a whitelist and a blacklist.
MD

# The repository's own README passes its own rules.
check readme 0 "" <"${repo}/README.md"

# Renovate's own names are lower case and must not trip Vale.Terms.
check renovate-names 0 "" <<'MD'
# Renovate

Renovate reads `renovate.json5` or renovate.json5 and renovate.json in a repo.

Shared presets live in [metio/renovate-config](https://github.com/metio/renovate-config).
MD

# Hedging matches the straight and the typographic apostrophe, and none.
check hedging-apostrophe 0 "hedging-apostrophe.md:3:1:Metio.Hedging:'It’s worth noting that' is filler — cut it or state the fact directly.
hedging-apostrophe.md:5:1:Metio.Hedging:'It's worth noting that' is filler — cut it or state the fact directly.
hedging-apostrophe.md:7:1:Metio.Hedging:'Its worth noting' is filler — cut it or state the fact directly.
hedging-apostrophe.md:9:14:Metio.Hedging:'it’s worth noting' is filler — cut it or state the fact directly." <<'MD'
# Hedging

It’s worth noting that the build is fast.

It's worth noting that the build is fast.

Its worth noting the build.

The build is it’s worth noting fast.
MD

exit "$failed"
