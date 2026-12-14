# hermes-prime MCP server

Native Claude Code surface for `hermes-prime`. Exposes the session-priming
conventions as MCP tools so a fresh session can call `get_conventions` once
at the top instead of relying on `CLAUDE.md` injection.

Pure stdlib. No third-party runtime dependencies.

mcp-name: io.github.hermes-labs-ai/hermes-prime

## Tools

- `get_conventions(scope_class?)` — returns the CLAUDE-fragment as raw markdown.
  Optional `scope_class` returns `fragments/<scope_class>.md` if it exists,
  else falls back to the default fragment.
- `list_scopes` — enumerates available scoped fragments.

## Install from PyPI (packaged console script)

`hermes-prime-mcp` is distributed on
[PyPI](https://pypi.org/project/hermes-prime-mcp/), so the server installs as a
standalone console script with no repo checkout required:

```bash
pip install hermes-prime-mcp
hermes-prime-mcp   # speaks MCP JSON-RPC over stdio
```

or run it without installing, via `uvx`:

```bash
uvx --from hermes-prime-mcp hermes-prime-mcp
```

Every version so far is a pre-release (`aN`), which is why
plain `pip install hermes-prime-mcp` resolves one without `--pre`: pip falls
back to a pre-release when no stable release satisfies the requirement, and
there is no stable release here to prefer. Verified 2026-09-18 on pip 24.0 and
on `uv`/`uvx`; the resulting console script answers `initialize` and
`tools/list` over stdio.

The commands above are unpinned. To stay on one release and its card,
replace `hermes-prime-mcp` after `--from` (or after `pip install`) with
`hermes-prime-mcp==VERSION`, using a version listed on PyPI.

A repository release and publication of the distribution are separate actions —
see [Packaging status](#packaging-status).

Register the server from your project directory. If you used `uvx`, keep that
launcher in the registration too; a one-off `uvx` run does not put the console
script on your shell's `PATH`:

```bash
claude mcp add --scope local hermes-prime -- uvx hermes-prime-mcp==0.2.1a3
```

If you used `pip install` and the console script is on `PATH`, register it directly:

```bash
claude mcp add --scope local hermes-prime -- hermes-prime-mcp
```

The packaged server reads the versioned convention card bundled in its wheel.
Set `HERMES_PRIME_FRAGMENT_ROOT=/path/to/your/project` only when you want it
to read a trusted custom `CLAUDE-fragment.md` instead (see
[Configuration](#configuration)).

## Manual stdio configuration

For a client that accepts an `mcpServers` JSON configuration, add this entry
using the client's documented configuration file or UI:

```json
{
  "mcpServers": {
    "hermes-prime": {
      "command": "uvx",
      "args": ["hermes-prime-mcp==0.2.1a3"]
    }
  }
}
```

Merge the entry into an existing `mcpServers` object if you already have one.
The client must be able to find `uvx` on its PATH. The first launch needs
access to PyPI; the server then reads its bundled card locally. Clients may use
a different configuration format or require a restart; follow their own
instructions.

### Check a generated configuration

- **The launcher cannot find the executable.** Keep `uvx` as the command and
  replace the entire argument list with the single pinned argument above.
  Some generators add `--from` and an extra package name, causing `uvx` to
  treat the versioned package name as an executable.
- **The tools appear but the card cannot be read.** For the bundled card,
  remove `HERMES_PRIME_FRAGMENT_ROOT` from the server environment. A literal
  `<HERMES_PRIME_FRAGMENT_ROOT>` placeholder overrides the bundled directory.
  For a custom card, set it to a trusted directory containing `CLAUDE-fragment.md`.

Restart the server. Call `list_scopes` and check for `default` and
`session-init`. Then call `get_conventions` with no arguments and check for
the card text. Listing scopes alone can succeed even when the default card
is unreadable.

## Register in Codex

Register the packaged read-only stdio server:

```bash
codex mcp add hermes-prime -- uvx --from hermes-prime-mcp hermes-prime-mcp
codex mcp list
```

Start a new Codex session, then request `get_conventions` to read the bundled convention card. The server exposes `get_conventions` and `list_scopes`. The initial `uvx` installation needs access to the package registry; the server itself reads its bundled card without editing project files or making network calls.

## Register in Gemini CLI

Register the same package in the current project:

```bash
gemini mcp add --scope project hermes-prime uvx --from hermes-prime-mcp hermes-prime-mcp
gemini mcp list
```

Start a new Gemini CLI session and request `get_conventions`. Project scope stores the registration in `.gemini/settings.json`; use `--scope user` when you want the server available across your projects. These commands preserve normal tool confirmation by omitting the `--trust` option.

## Register in Claude Code (from a repo checkout)

Run from the repository root. Local scope loads the command for your sessions
in the current project:

```bash
claude mcp add --scope local hermes-prime -- python3 "$PWD/mcp-server/hermes_prime_mcp.py"
```

For a private command available to your sessions across projects, use user
scope:

```bash
claude mcp add --scope user hermes-prime -- python3 "$PWD/mcp-server/hermes_prime_mcp.py"
```

Use `claude mcp get hermes-prime` or `claude mcp list` to verify registration;
both should report the server as Connected (verified with Claude Code 2.1.268
on 2026-09-11). The tools appear in sessions covered by the selected scope,
and the server's `initialize` instructions tell the session to call
`get_conventions` once before recursive or emergent work.

## Verify it works

From any directory, test the published package without a repository checkout:

```bash
printf '%s\n%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"get_conventions","arguments":{}}}' \
  | uvx --from hermes-prime-mcp hermes-prime-mcp
```

Expect two JSON-RPC responses: the first identifies the server; the second
contains the bundled convention card. This checks delivery, not whether a model
will follow the card.

To test a source checkout instead, run from the repository root:

```bash
printf '%s\n%s\n' \
  '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{}}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"get_conventions","arguments":{}}}' \
  | python3 "$PWD/mcp-server/hermes_prime_mcp.py"
```

Two JSON-RPC responses; second one contains the fragment markdown.

## Uninstall

```bash
claude mcp remove hermes-prime
```

Remove it from the same project/scope in which it was registered.

## Configuration

`HERMES_PRIME_FRAGMENT_ROOT` overrides the directory containing the default
`CLAUDE-fragment.md`. In a repository checkout the default is the repository
root; in a packaged install it is the immutable card bundled with the wheel.
Scoped fragments are bundled at
`mcp-server/fragments/<scope_class>.md` in a checkout.

## Tests

```bash
python3 -m pytest mcp-server/test_hermes_prime_mcp.py -v
```

15 tests, stdlib-only (subprocess + json), no `mcp` SDK dependency.

## Packaging status

- `pyproject.toml` (repo root) builds an sdist/wheel named `hermes-prime-mcp`
  exposing the `hermes-prime-mcp` console script via `python -m build`.
- `server.json` (repo root) is the MCP Registry manifest, matching the
  registry's `2025-12-11` `server.schema.json`.
- Source version `0.2.1a3` is tagged `v0.2.1a3` with a GitHub pre-release. That
  release does not by itself publish anything to PyPI or the MCP Registry.
- Published versions are listed by
  [PyPI](https://pypi.org/project/hermes-prime-mcp/) and, for
  `io.github.hermes-labs-ai/hermes-prime`, by the
  [MCP Registry](https://registry.modelcontextprotocol.io/v0.1/servers?search=io.github.hermes-labs-ai/hermes-prime).
- Registry clients compose `uvx <package>==<version>` from `server.json`, so it
  declares no `runtimeArguments` or `packageArguments`. CI replays that command
  against the built wheel.
- This repository is owned by `roli-lpci`, so its Actions token cannot publish
  the `io.github.hermes-labs-ai` name. Publish Registry revisions from the
  `hermes-labs-ai/.github` workflow.
- Before publishing, run `mcp-publisher validate server.json`; this verifies
  the live Registry contract without creating a listing.
- The package version declared by `server.json` is published to PyPI before
  Registry dispatch. The Registry listing is submitted only through the
  manually dispatched **Publish Hermes Prime to the MCP Registry** workflow
  in `hermes-labs-ai/.github`. It checks the selected `server.json` version and its live PyPI
  artifact, validates the manifest, then uses short-lived GitHub Actions
  OIDC—no stored Registry token.
