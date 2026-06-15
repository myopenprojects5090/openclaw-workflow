# OpenClaw OpenCode Workflow

Version: `0.9`

This project is the separate orchestration/executor workspace for the OpenClaw + OpenCode workflow.

The intent is:

- OpenClaw acts as the orchestrator.
- OpenCode acts as the coding executor.
- LM Studio exposes the local Qwen model through an OpenAI-compatible HTTP endpoint.
- Codex or ChatGPT performs high-quality planning and prompt-pack decomposition.
- Generated work happens in D-drive workspaces with guarded OpenCode permissions.

## Current Model Setup

- LLM server: LM Studio
- Endpoint: `http://127.0.0.1:1234/v1`
- Model: `qwen3.6-27b-uncensored-heretic-v2-native-mtp-preserved@q6_k`
- Context length currently used in LM Studio: `65536`
- K/V cache quant type: `Q8.0`

## Capabilities

This setup can:

- Run OpenCode against the local LM Studio Qwen model.
- Generate and edit files inside D-drive workspaces.
- Run OpenCode in host mode for convenience.
- Run OpenCode in container mode for safer autonomous execution.
- Use language profiles for Java/Gradle, Python, Node/Web, .NET, Go, Rust, or automatic stack selection.
- Run basic build/test commands for supported stacks.
- Use OpenCode web search/fetch when enabled by config.
- Block common risky actions by default, including external directory access, secret-file reads, package publishing, deploys, git push/commit, and install commands.
- Verify the container boundary with `run-security-check.ps1`.
- Expose a narrow MCP bridge for OpenClaw that can run only the hardened OpenCode container executor.
- Use explicit host-side scripts for GitHub authentication, commits, branch pushes, and PR creation.
- Create durable project memory files for every workspace so OpenClaw/WhatsApp sessions can be reset without losing project continuity.

## Project Size Guidance

This workflow is intended for large projects through small, sequenced tasks.

Good task size for the local Qwen model:

- 1 feature slice per prompt.
- 1 to 5 files per task.
- 1 class, module, route, endpoint, or component group per prompt.
- Exact files to create or modify.
- Exact verification commands.
- Clear architecture constraints and done criteria.

For Java/Spring Boot, prefer small prompts such as:

- One controller.
- One service.
- One subservice.
- One dependency client.
- One DTO or mapper group.
- One endpoint flow plus tests.

Avoid asking the local model to build a whole app in one prompt. The target workflow is:

```text
Large project idea
  -> Codex/ChatGPT creates a detailed plan
  -> Codex/ChatGPT breaks it into 10-50 small prompts
  -> OpenCode runs one prompt at a time
  -> security and quality checks run after each step
```

## Workspace Setup

Create a language-agnostic OpenCode workspace:

```powershell
.\setup-opencode-workspace.ps1 `
  -Project "new-product" `
  -Profile auto
```

Create a Java/Gradle workspace:

```powershell
.\setup-opencode-workspace.ps1 `
  -Project "spring-task" `
  -Profile java-gradle
```

Run OpenCode:

```powershell
.\run-opencode.ps1 `
  -Project "spring-task" `
  -Message "Inspect this workspace and create a short implementation plan only. Do not write files yet."
```

Launch the TUI:

```powershell
.\run-opencode.ps1 `
  -Project "spring-task" `
  -Tui
```

## Recommended Interaction Flow

1. Plan the project in Codex or ChatGPT.
2. Generate a small prompt pack.
3. Save prompts under:

```text
D:\OpenClawOpenCodeWorkflow\agent-workspaces\<project>\prompts
```

4. Run one prompt in safer container mode:

```powershell
.\run-opencode-container.ps1 `
  -Project "<project>" `
  -PromptFile "prompts\001_task.md" `
  -Json
```

5. Review the result and run the relevant build/test command.
6. Continue to the next prompt only after the current step is verified.

Treat the project files as durable memory. WhatsApp and OpenClaw chat history are convenient command channels, not the source of truth.

Use host mode for hands-on exploration:

```powershell
.\run-opencode.ps1 `
  -Project "<project>" `
  -Tui
```

Use container mode for autonomous work:

```powershell
.\run-opencode-container.ps1 `
  -Project "<project>" `
  -Json `
  -Message "Create one small component only. Include tests and README commands."
```

## Durable Project Memory

Every new workspace created by `setup-opencode-workspace.ps1` includes:

- `README.md`: project overview, exact run/test commands, and workspace rules.
- `CURRENT_STATE.md`: current goal, status, known issues, last completed task, next task, and verification state.
- `DECISIONS.md`: durable product and architecture decisions.
- `TASKS.md`: ready, in-progress, done, and blocked tasks.
- `CHECKPOINTS.md`: index of checkpoint summaries.
- `reports/checkpoints/`: timestamped checkpoint files.

Before an OpenCode task starts, the agent should read `README.md`, `CURRENT_STATE.md`, `DECISIONS.md`, and `TASKS.md`. After a task finishes, it should update `CURRENT_STATE.md` and `TASKS.md`, record important decisions in `DECISIONS.md`, and keep exact run/test commands in `README.md`.

Create a checkpoint after a verified task:

```powershell
.\write-project-checkpoint.ps1 `
  -Project "<project>" `
  -Summary "Implemented one focused feature slice." `
  -Verification "Ran the documented test command successfully." `
  -NextStep "Run the next prompt in prompts/."
```

This pattern lets you reset OpenClaw or WhatsApp sessions safely. A fresh session can resume by reading the project memory files instead of relying on a long chat transcript.

## OpenClaw Integration

OpenClaw is configured through an isolated profile named `opencode`.

Current hardening decisions:

- Keep OpenClaw state separate from the earlier `D:\LocalLLMStack` project.
- Keep the OpenClaw workspace at `D:\OpenClawOpenCodeWorkflow\openclaw-workspace`.
- Keep Windows Security blocking `node.exe` access to `%USERPROFILE%\Documents`.
- Do not install the OpenClaw gateway as a background service yet.
- Start the gateway in foreground only when actively testing OpenClaw.
- Disable OpenClaw default memory search unless a local/private provider is configured.

OpenClaw installed version:

```powershell
openclaw --version
```

Expected current version:

```text
OpenClaw 2026.6.6
```

### Gateway Operations

The OpenClaw gateway listens on local port `18789`.

Recommended status check:

```powershell
Get-NetTCPConnection -LocalPort 18789 -State Listen -ErrorAction SilentlyContinue
```

Recommended shutdown command:

```powershell
$gateway = Get-NetTCPConnection -LocalPort 18789 -State Listen -ErrorAction SilentlyContinue |
  Select-Object -First 1

if ($gateway) {
  Stop-Process -Id $gateway.OwningProcess -Force
}
```

Avoid hard-coding a PID such as `Stop-Process -Id 3612`; that PID changes each time the gateway starts.

Recommended foreground startup command:

```powershell
cd D:\OpenClawOpenCodeWorkflow
openclaw --profile opencode gateway run --force --verbose
```

Foreground mode is best when debugging because logs stay visible in the terminal.

Convenience helper:

```powershell
.\restart-openclaw-gateway.ps1
```

Other helper actions:

```powershell
.\restart-openclaw-gateway.ps1 -Action Status
.\restart-openclaw-gateway.ps1 -Action Stop
.\restart-openclaw-gateway.ps1 -Action Start
.\restart-openclaw-gateway.ps1 -Action Restart
.\restart-openclaw-gateway.ps1 -Action Start -Foreground
```

If shutdown fails with `Access is denied`, run the command from an Administrator PowerShell window. That usually means the existing gateway process was started elevated or by another owner context.

### WhatsApp Reply Troubleshooting

If WhatsApp messages are inbound but OpenClaw does not reply, check the logs:

```powershell
openclaw --profile opencode channels logs --channel whatsapp --lines 120
```

If the full gateway log shows `context_overflow`, `prompt too large`, or `suggestedAction=reset_or_new`, reset only the active WhatsApp group session:

```powershell
.\restart-openclaw-gateway.ps1 -Action Stop
.\reset-openclaw-whatsapp-session.ps1
.\restart-openclaw-gateway.ps1 -Action Start
```

This keeps the old transcript files on disk but removes the active group-to-session mapping so the next WhatsApp message starts a fresh session. If stop fails with `Access is denied`, stop the gateway from an Administrator PowerShell window first.

The project-local MCP bridge lives at:

```text
D:\OpenClawOpenCodeWorkflow\mcp\opencode-bridge
```

Install bridge dependencies:

```powershell
cd D:\OpenClawOpenCodeWorkflow\mcp\opencode-bridge
npm install
```

Register the bridge with OpenClaw after dependencies are installed:

```powershell
openclaw --profile opencode mcp add opencode-container `
  --command "C:\Users\Jack\scoop\apps\nodejs-lts\current\node.exe" `
  --arg "D:\OpenClawOpenCodeWorkflow\mcp\opencode-bridge\src\server.mjs" `
  --cwd "D:\OpenClawOpenCodeWorkflow\mcp\opencode-bridge" `
  --include run_opencode_container `
  --env "SystemRoot=C:\WINDOWS" `
  --env "windir=C:\WINDOWS" `
  --env "SystemDrive=C:" `
  --env "ComSpec=C:\WINDOWS\system32\cmd.exe" `
  --env "USERPROFILE=C:\Users\Jack" `
  --env "HOME=C:\Users\Jack" `
  --env "HOMEDRIVE=C:" `
  --env "HOMEPATH=\Users\Jack" `
  --env "USERNAME=Jack" `
  --env "USERDOMAIN=DESKTOP-TQP5PTE" `
  --env "APPDATA=C:\Users\Jack\AppData\Roaming" `
  --env "LOCALAPPDATA=C:\Users\Jack\AppData\Local" `
  --env "ProgramFiles=C:\Program Files" `
  --env "ProgramData=C:\ProgramData" `
  --env "TEMP=C:\Users\Jack\AppData\Local\Temp" `
  --env "TMP=C:\Users\Jack\AppData\Local\Temp" `
  --env "Path=C:\Users\Jack\scoop\apps\nodejs-lts\current;C:\Users\Jack\scoop\apps\nodejs-lts\current\bin;C:\Program Files\Docker\Docker\resources\bin;C:\WINDOWS\system32;C:\WINDOWS;C:\WINDOWS\System32\WindowsPowerShell\v1.0"
```

Verify OpenClaw can see the bridge:

```powershell
openclaw --profile opencode mcp list
openclaw --profile opencode mcp probe opencode-container
```

Expected probe result:

```text
opencode-container: 1 tools
```

The bridge invokes Docker directly from Node instead of shelling through PowerShell. This avoids Windows MCP environment edge cases while preserving the hardened container boundary.

Verified proof:

```text
OpenClaw agent -> LM Studio Qwen model -> MCP bridge -> Dockerized OpenCode -> workspace file
```

Proof file:

```text
D:\OpenClawOpenCodeWorkflow\agent-workspaces\container-smoke\openclaw_mcp_smoke.txt
```

Expected content:

```text
openclaw mcp ok
```

## Containerized Executor

For autonomous or less-trusted runs, prefer the Dockerized OpenCode launcher. It mounts only one workspace and does not mount the host home directory, SSH keys, secrets, or Docker socket.

Create a workspace configured for container access to LM Studio:

```powershell
.\setup-opencode-workspace.ps1 `
  -Project "container-smoke" `
  -Profile auto `
  -LmStudioBaseUrl "http://host.docker.internal:1234/v1"
```

Build the executor image:

```powershell
.\run-opencode-container.ps1 `
  -Project "container-smoke" `
  -Build `
  -Version
```

Verify the local model is visible from inside the container:

```powershell
.\run-opencode-container.ps1 `
  -Project "container-smoke" `
  -ListModels
```

Run a contained task:

```powershell
.\run-opencode-container.ps1 `
  -Project "container-smoke" `
  -Json `
  -Message "Create hello.txt in this workspace only with the text hello from container."
```

Run the automated security/smoke check:

```powershell
.\run-security-check.ps1
```

Rebuild the executor image as part of the check:

```powershell
.\run-security-check.ps1 -Build
```

## GitHub Workflow

GitHub write access is intentionally kept outside the autonomous OpenCode container.

Recommended split:

- OpenClaw orchestrates tasks and calls the narrow MCP bridge.
- OpenCode edits files and runs tests inside the workspace.
- OpenCode may inspect `git status`, `git diff`, `git log`, branch name, and remotes.
- Host-side scripts perform commits, pushes, and PR creation only after explicit operator approval.

GitHub CLI is installed with Scoop:

```powershell
gh --version
```

Authenticate GitHub CLI from your normal terminal:

```powershell
.\github-login.ps1
```

Check authentication:

```powershell
gh auth status
```

Inspect a workspace repository:

```powershell
.\git-workspace-status.ps1 -Project "<project>"
```

Create an approved local branch and commit:

```powershell
.\git-approved-commit.ps1 `
  -Project "<project>" `
  -Branch "feature/my-change" `
  -Message "Implement my change"
```

Create an approved GitHub PR:

```powershell
.\github-approved-pr.ps1 `
  -Project "<project>" `
  -Title "Implement my change" `
  -Body "Summary and verification notes." `
  -Base "main"
```

For unattended scripted runs, the scripts support `-Yes`, but use that only after reviewing `git status` and the diff.

## Supported Profiles

- `auto`: Codex/OpenClaw chooses the best stack.
- `java-gradle`: Java/Spring Boot with Gradle preferred.
- `python`: Python CLI/library/app with pytest.
- `node`: Node.js service or tool.
- `web`: Website or frontend app.
- `dotnet`: .NET app or service.
- `go`: Go service, CLI, or batch process.
- `rust`: Rust CLI, service, or library.
- `generic`: fallback.

## Security Posture

- Workspaces are created under `D:\OpenClawOpenCodeWorkflow\agent-workspaces` by default.
- OpenCode uses project-local `opencode.json`.
- External directories are denied.
- Secret-like files are denied.
- Install, publish, deploy, push, and commit commands are denied by default.
- Web search and web fetch are allowed.
- Gradle is preferred through a wrapper or the Dockerized `run-gradle.ps1` helper.
- The containerized executor runs as a non-root user with one workspace mount, no Docker socket, no host home directory, a read-only container filesystem, tmpfs-only home/temp directories, CPU/memory/PID limits, dropped Linux capabilities, and `no-new-privileges`.

## Version History

### 0.9

- Added durable project memory files to new OpenCode workspaces:
  - `CURRENT_STATE.md`
  - `DECISIONS.md`
  - `TASKS.md`
  - `CHECKPOINTS.md`
  - `reports/checkpoints/`
- Updated prompt templates to require reading and updating project memory around each implementation task.
- Added `write-project-checkpoint.ps1` for timestamped verification checkpoints.
- Documented file-backed memory as the source of truth for resumable OpenClaw/OpenCode workflows.

### 0.8

- Added WhatsApp no-reply troubleshooting for context-overflow failures.
- Added `reset-openclaw-whatsapp-session.ps1` to reset only the active WhatsApp group session mapping while preserving old transcripts.

### 0.7

- Added OpenClaw gateway startup, shutdown, status, and restart instructions.
- Added `restart-openclaw-gateway.ps1` for PID-safe gateway operations.
- Documented why gateway shutdown should discover the current listener instead of using a hard-coded PID.

### 0.6

- Installed GitHub CLI through Scoop.
- Added explicit host-side Git/GitHub scripts:
  - `github-login.ps1`
  - `git-workspace-status.ps1`
  - `git-approved-commit.ps1`
  - `github-approved-pr.ps1`
- Kept OpenCode container permissions read-only for GitHub operations: inspect allowed, commit/push denied.
- Documented the approved GitHub workflow.

### 0.5

- Added project-local MCP bridge for OpenClaw.
- Bridge exposes only `run_opencode_container`.
- Bridge validates project names, prompt paths, booleans, timeout, and message size before calling the hardened OpenCode container runner.
- Bridge can optionally refresh the cached hardened Docker image through the existing runner.
- Documented isolated OpenClaw profile and foreground-gateway security posture.
- Configured OpenClaw `opencode` profile for LM Studio and the local Qwen model.
- Reworked the bridge to invoke Docker directly from Node instead of relying on PowerShell under MCP.
- Verified OpenClaw can invoke the MCP bridge and create a workspace file through Dockerized OpenCode.

### 0.4

- Added automated container security/smoke check.
- Security check verifies scripts, config, Docker image, LM Studio access, container boundary controls, and workspace write smoke.
- Security check writes JSON reports under `reports/`.

### 0.3

- Added Dockerized OpenCode executor image.
- Added container launcher with one-workspace mount.
- Added runtime hardening: non-root user, read-only filesystem, no Docker socket, CPU/memory/PID limits, dropped capabilities, and tmpfs-only home/temp directories.

### 0.2

- Added language-agnostic workspace profiles.
- Added safe verification commands across common stacks.
- Added OpenCode prompt templates for stack selection and component work.

### 0.1

- Added OpenCode executor foundation.
- Added hardened OpenCode config template.
- Added LM Studio/Qwen provider configuration.
- Added Gradle-preferred Java profile.

### 0.0

- Initial separation from `D:\LocalLLMStack`.
