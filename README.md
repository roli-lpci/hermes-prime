<div align="center">

<h1>hermes-prime</h1>

**Deliver a versioned convention card to a fresh Claude Code session.**

[![CI](https://github.com/hermes-labs-ai/hermes-prime/actions/workflows/ci.yml/badge.svg)](https://github.com/hermes-labs-ai/hermes-prime/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Status: alpha](https://img.shields.io/badge/status-alpha-orange.svg)](#status)

</div>

Start each session with the same rules for checking assumptions and reviewing
work. The read-only MCP server returns the [Hermes Labs convention card](CLAUDE-fragment.md)
on request without editing your project. The [Bash installer](#install-bash-binary)
writes a snapshot into the project’s `CLAUDE.md`. Neither path can guarantee
that a model follows the conventions.

## Inspect the tools before installing

[![Hermes Prime MCP server on Glama](https://glama.ai/mcp/servers/roli-lpci/hermes-prime/badges/score.svg)](https://glama.ai/mcp/servers/roli-lpci/hermes-prime)

Browse [`list_scopes`](https://glama.ai/mcp/servers/roli-lpci/hermes-prime/tools/list_scopes)
and [`get_conventions`](https://glama.ai/mcp/servers/roli-lpci/hermes-prime/tools/get_conventions)
on Glama. Its tool definition score measures how clearly the tools are
described. It does not establish that a model will use them correctly.

## MCP server (Claude Code native)

From your project directory, register the pinned [alpha release](https://pypi.org/project/hermes-prime-mcp/0.2.1a3/)
for your own Claude Code sessions in this project. You need `uvx` on your
PATH and access to PyPI on first launch. No repository checkout is required.

```bash
claude mcp add --scope local hermes-prime -- uvx hermes-prime-mcp==0.2.1a3
```

Start a fresh session in that directory and try this request.

> Call `list_scopes`, then call `get_conventions` with no arguments.
> Show me the scope names and the first heading of the card.

Expect `default` and `session-init`, followed by a heading beginning
**Session conventions**. This checks that the server can read the bundled
card, even if the client already reports a connection.

If a generated setup fails, [check the launch arguments and optional card
directory](mcp-server/README.md#manual-stdio-configuration).

### Run from source instead

From the repository root, use this alternative to the package command.

```bash
claude mcp add --scope local hermes-prime -- python3 "$PWD/mcp-server/hermes_prime_mcp.py"
```

Use `--scope user` only if you want the same server across projects.
See the [MCP guide](mcp-server/README.md) for custom cards, other clients,
verification and removal. The server uses the Python standard library
and makes no model or network calls.

## Install (bash binary)

```bash
git clone https://github.com/hermes-labs-ai/hermes-prime.git
cd hermes-prime
ln -s "$PWD/bin/hermes-session-init" /usr/local/bin/hermes-session-init
hermes-session-init --check
```

You can also symlink into `~/bin/`. The script reads the same card as the MCP
server. Set `HERMES_SESSION_INIT_FRAGMENT=/path/to/custom.md` for a custom
Bash snapshot. Running `--inject` again leaves an existing marked block
unchanged. To refresh an unedited snapshot, uninject and then inject again.
Review any edits to the block first.

## Quickstart

```bash
# Require the fragment; report optional companion tools as information
hermes-session-init --check

# Print the fragment to stdout (pipe-friendly)
hermes-session-init --print

# Inject the fragment into a project's CLAUDE.md (idempotent, backs up existing)
hermes-session-init --inject ~/Documents/projects/some-project

# Remove the fragment cleanly (anchored on the marker)
hermes-session-init --uninject ~/Documents/projects/some-project
```

## What it does

| Subcommand | Behavior | Exit |
|---|---|---|
| `--check` | Requires only the fragment file. Reports hermes-ground, hermes-rubric-blinded, and the handbook as optional informational companions. | 0 fragment present / 1 fragment missing |
| `--print` | Prints the CLAUDE-fragment to stdout. Useful for piping into `--append-system-prompt` or for inspection. | 0 |
| `--inject <project>` | Appends the fragment to `<project>/CLAUDE.md` between markers. Backs up existing `CLAUDE.md` to `CLAUDE.md.bak.<timestamp>`. Idempotent: re-running is a no-op. | 0 |
| `--uninject <project>` | Removes the exact suffix added by `--inject`, byte-restoring pre-existing content or removing a `CLAUDE.md` created by injection. Falls back to line-preserving marker removal for edited blocks, or the latest backup when no marker remains. | 0 ok / 1 not-found |

> Note: `hermes-ground` is an internal Hermes Labs grounding tool. It is not publicly released; the convention simply describes the orchestrator behavior it triggers.

## What gets injected

A short markdown block containing:

1. **Grounding triggers** — the 7 conditions under which the orchestrator should call `hermes-ground` for an external reality check.
2. **Self-contained conventions** — calibration, rubric pass-through, grounding, and name discipline.
3. **Tool map** — functional categories, Hermes Labs implementations, and manual fallbacks.
4. **The rule most often forgotten mid-session** — no noun-phrase label until a file exists at a path.

See [`CLAUDE-fragment.md`](CLAUDE-fragment.md) for the full text. The fragment is the contract.

## Preliminary evals

Three honest evals live in [`evals/`](evals/):

- **E1 — convention-recall test:** does a fresh `claude --print` session injected with the fragment correctly identify `hermes-ground` as the external-grounding tool, vs an un-injected session?
- **E2 — idempotency stress:** inject 5x in a row, assert size delta ≤ 2 chars.
- **E3 — uninject roundtrip:** inject → uninject → require identical raw pre/post hashes.

Run them: `bash evals/preliminary-bootstrap-eval.sh`. Protocol in [`evals/EVAL-PROTOCOL.md`](evals/EVAL-PROTOCOL.md). Run transcripts at [`evals/runs/`](evals/runs/). Null results published unredacted per the standing convention.

## How it relates to the other Hermes Labs tools

`hermes-prime` is a convention-delivery surface among the Hermes Labs open-source
tools. It does not replace companion tools and does not ensure that they are
called.

- [`hermes-rubric`](https://github.com/hermes-labs-ai/hermes-rubric) — evidence-first scoring; the convention "every shippable artifact passes through a BLINDed rubric" points here.
- [`hermes-blind`](https://github.com/hermes-labs-ai/hermes-blind) — a separately invoked multi-turn recovery scaffold.

## Status

**Source version 0.2.1a3 — alpha.** It is tagged `v0.2.1a3` and published as a
[GitHub pre-release](https://github.com/hermes-labs-ai/hermes-prime/releases/tag/v0.2.1a3).

The MCP distribution is a separate surface: `hermes-prime-mcp` `0.2.1a3` is on
[PyPI](https://pypi.org/project/hermes-prime-mcp/), and
`uvx --from hermes-prime-mcp hermes-prime-mcp` runs it without a checkout.
`server.json` declares MCP Registry revision `0.2.1-alpha.3.1` under
`io.github.hermes-labs-ai/hermes-prime`. This metadata update keeps the same
package and serves the bundled card by default. Set
[`HERMES_PRIME_FRAGMENT_ROOT`](mcp-server/README.md) only when using a trusted
custom card. Remove any placeholder for that variable from copied configurations.

The mechanism suite contains 11 Bash assertions plus 15 MCP tests. E1 is one
author-run three-question control/treatment observation; it is preliminary
convention-recall evidence, not evidence that the tool prevents drift or
improves downstream task performance.

If E1 returns a null result on a larger sweep, that gets published, not papered over. Same standing convention as the rest of the Hermes Labs open-source tools.

## Local mechanism gate

Before requesting any push or release, run the local mechanism gate:

```bash
./scripts/local-ci.sh
```

It runs ShellCheck, the 11-assertion Bash suite, the 15-test MCP suite, and
fragment size/marker checks. The hosted workflow (`.github/workflows/ci.yml`)
runs the same suites on macOS and Ubuntu. Exit 0 is evidence only for those named checks at the
current tree; it is not push, release, or publication authorization.

## License

MIT. See [LICENSE](LICENSE).

---

Built by [Hermes Labs](https://hermes-labs.ai).

## About Hermes Labs

Hermes Labs is an agentic infrastructure company building the reliability layer for autonomous systems. This repository is one small
mechanism in that portfolio; its claims are limited to behavior exercised by
the checks above.

For enterprise deployments and AI-reliability engagements: 
roli@hermes-labs.ai · hermes-labs.ai

On naming. Hermes Labs is named for Hermes, the Greek messenger god — 
patron of communication and interpretation, the herald who carries 
meaning between worlds. The thread to the work: hermeneutics, the 
theory of interpretation that takes its name from Hermes, is the 
philosophical anchor for an agentic infrastructure company whose substrate
is linguistic. Not affiliated with NousResearch's Hermes LLM line or 
their hermes-agent framework — different companies, different work.

Founder: Rolando (Roli) Bosch.
Site: hermes-labs.ai
Citation: Bosch, R. (2026). Hermes Labs: AI reliability engineering for 
production agents and LLM applications. https://hermes-labs.ai
