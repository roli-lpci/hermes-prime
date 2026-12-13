#!/bin/bash
# Fail closed when current authority surfaces reintroduce known-retired claims,
# private workstation paths, or inconsistent source-version metadata.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

SOURCE_VERSION="0.2.1a3"
AUTHORITY_FILES=(
    README.md
    llms.txt
    CLAUDE-fragment.md
    CITATION.cff
    SECURITY.md
    INTENT.md
    CHANGELOG.md
    evals/EVAL-PROTOCOL.md
    evals/runs/2026-04-25/RESULTS.md
)

fail=0

if grep -Eiq \
    'transfer[- ]entropy|token[- ]efficiency|n[[:space:]]*=[[:space:]]*74|~70%|most of our publish-readiness misses|Stop .*drift|work from drifting in its first 30 minutes|drift-prevention|hermes[- ]seal|cryptographic containment' \
    "${AUTHORITY_FILES[@]}"; then
    echo "FAIL: current authority surface contains a retired or unsupported claim" >&2
    fail=1
fi

if git grep -qE '(/Users/|/home/|/var/folders/)' -- . ':!scripts/check-public-truth.sh'; then
    echo "FAIL: tracked current tree contains a private absolute-path pattern" >&2
    fail=1
fi

if [[ -e .hermes-seal.yaml ]]; then
    echo "FAIL: dormant attestation placeholder remains in the current tree" >&2
    fail=1
fi

for file in README.md SECURITY.md CITATION.cff CHANGELOG.md llms.txt \
    bin/hermes-session-init INTENT.md AGENTS.md mcp-server/README.md \
    evals/EVAL-PROTOCOL.md; do
    if ! grep -qF "$SOURCE_VERSION" "$file"; then
        echo "FAIL: $file does not identify source version $SOURCE_VERSION" >&2
        fail=1
    fi
done

# The release gate compares these declarations, so each must be exact.
if ! grep -qxF "version = \"$SOURCE_VERSION\"" pyproject.toml; then
    echo "FAIL: pyproject.toml does not declare version $SOURCE_VERSION" >&2
    fail=1
fi
if ! grep -qxF "version: \"$SOURCE_VERSION\"" CITATION.cff; then
    echo "FAIL: CITATION.cff does not declare version $SOURCE_VERSION" >&2
    fail=1
fi
if ! grep -qF "\"version\": \"$SOURCE_VERSION\"" codemeta.json; then
    echo "FAIL: codemeta.json does not declare version $SOURCE_VERSION" >&2
    fail=1
fi
first_heading="$(grep -m1 '^## \[' CHANGELOG.md || true)"
if ! [[ "$first_heading" =~ ^"## [$SOURCE_VERSION] - "[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]]; then
    echo "FAIL: first CHANGELOG release heading is not a dated [$SOURCE_VERSION]" >&2
    fail=1
fi

# A tagged version must not still describe itself as waiting for release.
# The CHANGELOG is scanned only down to the previous release heading.
stale='unreleased|source candidate|alpha candidate|no public release|there is no public'
current_changelog="$(awk '/^## \[/ { if (++n == 2) exit } { print }' CHANGELOG.md)"
if grep -Eiq "$stale" README.md llms.txt SECURITY.md INTENT.md AGENTS.md CITATION.cff \
    codemeta.json mcp-server/README.md bin/hermes-session-init evals/EVAL-PROTOCOL.md \
    || grep -Eiq "$stale" <<<"$current_changelog"; then
    echo "FAIL: a current surface still describes version $SOURCE_VERSION as unreleased" >&2
    fail=1
fi

if [[ "$fail" -ne 0 ]]; then
    exit 1
fi

echo "PASS: current public-truth and source-version checks"
