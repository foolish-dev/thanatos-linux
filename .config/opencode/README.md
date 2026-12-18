# OpenCode Configuration

OpenCode ([opencode.ai](https://opencode.ai)) agent + provider + MCP setup for this dotfiles environment. Authoritative config lives in [`opencode.json`](./opencode.json).

## Layout

```text
.config/opencode/
├── opencode.json         # providers, MCP servers, agents
├── tui.json              # TUI settings (system theme)
├── agent/                # agent markdown (prompt + frontmatter)
│   ├── docs.md           # mirrored from heimdall_opencode
│   └── git-committer.md  # mirrored from heimdall_opencode
└── agents.json           # legacy agent metadata (kept for reference)
```

The agents in `agent/` and the `weather` MCP demo come from [SuperClaude-Org/heimdall_opencode](https://github.com/SuperClaude-Org/heimdall_opencode). On its first run opencode writes `package.json`, `bun.lock`, `node_modules/` and its own `.gitignore` here, for `@opencode-ai/plugin`; that `.gitignore` keeps all four out of git.

## Providers

One local provider, `ogre`: the [ogre](https://github.com/foolish-dev/ogre) server (`ogre.service`) that teleia also uses. It must be running before use.

| Key | Endpoint | Models |
|---|---|---|
| `ogre` | `http://127.0.0.1:11435/v1` | `hf.co_FoolDev_Thanatos-27B-HERETIC` (default, 32K window), `hf.co_FoolDev_Janus-35B-HERETIC` (262K), `hf.co_FoolDev_Legion-35B-A3B-MONK` (32K) |

The IDs are ogre's store names (`curl -s 127.0.0.1:11435/api/tags`). Commented-out stubs for `anthropic` and `google` exist in `opencode.json` for when API keys are available.

## MCP Servers

| Server | Type | Notes |
|---|---|---|
| `scythe` | local stdio | Bridges to the scythe-server backend on `127.0.0.1:8888` (managed by `scythe-server.service`) |
| `context7` | remote (streamable HTTP) | Library docs & code samples — `https://mcp.context7.com/mcp` (bearer auth via `CONTEXT7_API_KEY`, anonymous also works) |
| `filesystem` | local stdio | `@modelcontextprotocol/server-filesystem`, limited to the project folders listed in `opencode.json` (missing ones are skipped). `delete_file` and `delete_directory` ask before deleting |
| `github` | local stdio | GitHub's `github-mcp-server stdio` (AUR `github-mcp-server-bin`, installed by `dotctl install`), started by `~/.local/bin/github-mcp` with its token from the keyring — see the main README's Secrets section |
| `fetch` | local stdio | `@tokenizin/mcp-npx-fetch` — generic HTTP fetcher |
| `playwright` | local stdio | `@playwright/mcp` (version-pinned in `opencode.json`) — headless browser automation |
| `sequential-thinking` | local stdio | `@modelcontextprotocol/server-sequential-thinking` — multi-step reasoning |
| `memory` | local stdio | `@modelcontextprotocol/server-memory` — knowledge-graph memory, kept in `~/.local/share/opencode/memory.jsonl` so a version bump does not empty it |
| `weather` | local stdio | `@h1deya/mcp-server-weather` via npx (demo, from heimdall_opencode) |

## Agents

| Key | Mode | Tools | Purpose |
|---|---|---|---|
| `scythe-analyst-context7` | primary | scythe, context7 | Authorized pentest / CTF recon with Scythe + docs lookup |
| `superclaude-architect-context7` | primary | context7 | Codebase architect with Context7 library research |
| `build` | primary | scythe, context7 | Build systems, CI/CD, infrastructure code |
| `analyze` | primary | scythe, context7 | Security-focused code review |
| `docs` | subagent | — | Documentation writer (from heimdall_opencode) |
| `git-committer` | subagent | — | Conventional commits + push helper (from heimdall_opencode) |

Invoke from chat with `@<key>` (e.g. `@build`, `@git-committer`). Don't prefix the key with `@` in `opencode.json`.

## Scythe Quick Reference

Once the `scythe-server.service` is running, the `scythe-analyst-context7` agent can drive 150+ security tools. A few common commands the agent has at its disposal:

| Tool | Example |
|---|---|
| `rustscan` / `nmap` / `masscan` | `rustscan -r 192.168.1.0/24 --top-ports 1000` |
| `nuclei` / `nikto` / `zaproxy` | `nuclei -u https://target -severity high,medium` |
| `sqlmap` | `sqlmap -u "http://target/page?id=1"` |
| `ffuf` / `gobuster` / `dirsearch` | `ffuf -w wordlist.txt -u https://target/FUZZ` |
| `wafw00f` | `wafw00f target.com` |

**Authorization reminder:** only scan systems you own or have written permission to test.

## Troubleshooting

```bash
# Scythe backend
systemctl --user status scythe-server
systemctl --user restart scythe-server
curl -s http://127.0.0.1:8888/health | jq '.'

# ogre (the model server)
systemctl --user status ogre
curl -s http://127.0.0.1:11435/api/tags | jq -r '.models[].name'
```

For the full dotfiles setup guide see the [repo README](../../README.md).
