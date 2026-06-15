# OpenCode Container MCP Bridge

This MCP server gives OpenClaw one narrow tool:

- `run_opencode_container`

The tool runs `run-opencode-container.ps1` and only accepts:

- an existing project name under `agent-workspaces`
- either a relative prompt file or a direct message
- an optional timeout
- an optional cached Docker image rebuild

It does not expose arbitrary shell execution.

## Install

```powershell
cd D:\OpenClawOpenCodeWorkflow\mcp\opencode-bridge
npm install
```

## Run

```powershell
npm start
```

OpenClaw should register this as a stdio MCP server after dependencies are installed.
