# OpenClaw + OpenCode Workflow Handoff

Paste this into the new Codex/ChatGPT account to continue the work.

```markdown
You are helping me continue a local agentic engineering workflow project on Windows.

## Current Project

Project path:

`D:\OpenClawOpenCodeWorkflow`

This is separate from an earlier Python-focused project at:

`D:\LocalLLMStack`

Do not mix the two.

The purpose of `D:\OpenClawOpenCodeWorkflow` is to build a secure, practical local agentic engineering workflow:

- Codex/ChatGPT does high-quality planning and prompt-pack decomposition.
- OpenClaw acts as the orchestrator and convenient chat/WhatsApp interface.
- OpenCode acts as the coding executor.
- LM Studio serves a local model through an OpenAI-compatible HTTP endpoint.
- Generated projects live under `D:\OpenClawOpenCodeWorkflow\agent-workspaces\<project-name>`.

The workflow should be language-agnostic, but I commonly use Java/Spring Boot. For Java I prefer:

`Controller -> Service -> SubService -> DependencyClient`

## Current Model Setup

I am using LM Studio.

Endpoint:

`http://127.0.0.1:1234/v1`

Current model:

`qwen3.6-27b-uncensored-heretic-v2-native-mtp-preserved@q6_k`

LM Studio context length:

`65536`

K/V cache quant type:

`Q8.0`

## Current Tooling Setup

- OpenClaw is installed and configured with profile `opencode`.
- OpenCode is installed.
- Docker Desktop is installed and should be running when using the containerized executor.
- GitHub CLI is installed.
- WhatsApp channel is configured in OpenClaw and linked.
- Current WhatsApp group id: `120363408995578433@g.us`
- OpenClaw gateway listens on `127.0.0.1:18789`.
- Current OpenClaw version observed: `OpenClaw 2026.6.6`

## Current Repository/Project State

Important files/scripts currently exist:

- `README.md`
- `setup-opencode-workspace.ps1`
- `run-opencode.ps1`
- `run-opencode-container.ps1`
- `run-security-check.ps1`
- `restart-openclaw-gateway.ps1`
- `reset-openclaw-whatsapp-session.ps1`
- `git-workspace-status.ps1`
- `git-approved-commit.ps1`
- `github-approved-pr.ps1`
- `github-login.ps1`
- `transcribe-whisper.ps1`
- `whatsapp-audio-local-whisper.patch.json5`
- `whatsapp-mention-patterns.patch.json5`
- `whatsapp-test-group-policy.patch.json5`

Important directories:

- `agent-workspaces`
- `openclaw-workspace`
- `openclaw-workspace\memory`
- `mcp\opencode-bridge`
- `opencode-profiles\secure-executor`
- `prompt_templates\opencode`
- `docker`
- `models\whisper`
- `reports`

The README is currently at version `0.8`.

Version history so far:

- `0.0`: initial separation from `D:\LocalLLMStack`
- `0.1`: OpenCode executor foundation, hardened config, LM Studio/Qwen config, Gradle-preferred Java profile
- `0.2`: language-agnostic workspace profiles and prompt templates
- `0.3`: Dockerized OpenCode executor
- `0.4`: automated container security/smoke check
- `0.5`: OpenClaw MCP bridge to Dockerized OpenCode
- `0.6`: GitHub CLI and approved Git/GitHub scripts
- `0.7`: OpenClaw gateway startup/shutdown/restart docs and helper
- `0.8`: WhatsApp no-reply context-overflow troubleshooting and session reset helper

## Security Posture

Security matters.

Current intended posture:

- OpenCode edits only inside project workspaces.
- Containerized OpenCode should be preferred for autonomous or less-trusted runs.
- Container executor mounts only one workspace.
- No host home directory mount.
- No Docker socket mount.
- No SSH/secrets mount.
- Container runs non-root.
- Container uses read-only filesystem with tmpfs home/temp.
- Docker runtime hardening includes CPU/memory/PID limits, dropped Linux capabilities, and `no-new-privileges`.
- GitHub write operations are kept outside the autonomous container.
- GitHub commit/push/PR scripts require explicit host-side operator approval.
- Windows Security blocked `node.exe` from accessing `%USERPROFILE%\Documents`; this should remain blocked.
- OpenClaw should not have unrestricted filesystem/GitHub power unless intentionally configured.

## OpenCode Workflow

Create a workspace:

```powershell
cd D:\OpenClawOpenCodeWorkflow

.\setup-opencode-workspace.ps1 `
  -Project "my-project" `
  -Profile auto
```

Create Java/Gradle workspace:

```powershell
.\setup-opencode-workspace.ps1 `
  -Project "spring-task" `
  -Profile java-gradle
```

Run OpenCode host mode:

```powershell
.\run-opencode.ps1 `
  -Project "spring-task" `
  -Message "Inspect this workspace and create a short implementation plan only. Do not write files yet."
```

Launch OpenCode TUI:

```powershell
.\run-opencode.ps1 `
  -Project "spring-task" `
  -Tui
```

Run container mode:

```powershell
.\run-opencode-container.ps1 `
  -Project "<project>" `
  -Json `
  -Message "Create one small component only. Include tests and README commands."
```

Run prompt file:

```powershell
.\run-opencode-container.ps1 `
  -Project "<project>" `
  -PromptFile "prompts\001_task.md" `
  -Json
```

## OpenClaw Gateway Commands

Status:

```powershell
.\restart-openclaw-gateway.ps1 -Action Status
```

Start:

```powershell
.\restart-openclaw-gateway.ps1 -Action Start
```

Stop:

```powershell
.\restart-openclaw-gateway.ps1 -Action Stop
```

Restart:

```powershell
.\restart-openclaw-gateway.ps1 -Action Restart
```

Foreground/debug start:

```powershell
.\restart-openclaw-gateway.ps1 -Action Start -Foreground
```

Manual foreground start:

```powershell
cd D:\OpenClawOpenCodeWorkflow
openclaw --profile opencode gateway run --force --verbose
```

Avoid hard-coding PIDs like:

```powershell
Stop-Process -Id 3612
```

The PID changes. The helper discovers the process listening on port `18789`.

If stopping fails with `Access is denied`, the gateway may be elevated. Use an Administrator PowerShell window.

## WhatsApp Setup/Behavior

WhatsApp is linked and working.

Messages should mention OpenClaw, for example:

```text
OpenClaw, reply with exactly hello
```

Mention behavior was patched to support variants like:

- `openclaw`
- `open claw`
- `claw`

Voice notes were enabled using local Whisper.

Installed:

- `ffmpeg`
- `whisper-cpp`

Whisper model:

`D:\OpenClawOpenCodeWorkflow\models\whisper\ggml-base.en.bin`

Important issue fixed:

OpenClaw refused Scoop ffmpeg because it was under the user profile. OpenClaw trusts:

`C:\Program Files\ffmpeg\bin\ffmpeg.exe`

So ffmpeg and ffprobe were copied there.

Verified audio pipeline:

`WhatsApp voice note -> OGG received -> ffmpeg conversion -> whisper-cli transcription -> mention detected -> OpenClaw reply`

Current quality note:

`ggml-base.en.bin` can mishear "OpenClaw" as something else. Future improvement: upgrade to `small.en` or `medium.en` Whisper model for better voice note accuracy.

## WhatsApp No-Reply Issue and Fix

A recent issue occurred:

- WhatsApp inbound messages were received.
- No response was sent.

Logs showed:

```text
Context overflow: prompt too large for the model
auto-compaction failed
suggestedAction=reset_or_new
```

Meaning:

- OpenClaw was keeping the WhatsApp group as one growing session.
- It tried to include too much session history.
- Compaction failed.
- The active group session became blocked.

Fix used:

```powershell
.\restart-openclaw-gateway.ps1 -Action Stop
.\reset-openclaw-whatsapp-session.ps1
.\restart-openclaw-gateway.ps1 -Action Start
```

This removes only the active WhatsApp group session mapping and preserves old transcript files.

Direct delivery was tested successfully after reset:

```text
session reset ok
```

## Important Design Realization

OpenClaw currently has session history, but not reliable long-term memory in our setup.

Memory search is currently disabled.

The industry-standard strategy is not to feed the whole chat history forever. Instead:

- Keep active chat sessions short.
- Maintain durable project state in files.
- Use rolling summaries/checkpoints.
- Use task-scoped sessions.
- Optionally add retrieval/RAG later.

For this workflow:

`WhatsApp = command interface`

`OpenClaw = orchestrator`

`Project files = durable memory/source of truth`

`OpenCode = task executor`

`Codex/ChatGPT = high-quality planner/prompt-pack generator`

Do not rely on WhatsApp history as memory.

## Recommended Next Work: Practical v1 File-Based Memory Strategy

This is the next planned improvement.

Goal:

Make project files the durable memory so OpenClaw sessions can be reset freely without losing project continuity.

Recommended v1 files per generated project:

- `CURRENT_STATE.md`
- `DECISIONS.md`
- `TASKS.md`
- maybe `CHECKPOINTS.md` or `reports/checkpoints/`
- existing `README.md`
- existing `prompts/`
- existing `reports/`

Recommended behavior:

Every project workspace should start with these files.

Every prompt/task should require the local agent to:

1. Read `CURRENT_STATE.md`, `DECISIONS.md`, `TASKS.md`, and `README.md`.
2. Perform the requested focused task.
3. Run verification.
4. Update `CURRENT_STATE.md`.
5. Update `TASKS.md`.
6. Add important architecture/product decisions to `DECISIONS.md`.
7. Include exact run/test commands in `README.md`.

Why v1 is recommended:

- Low risk.
- Quick to implement.
- Language-agnostic.
- Works with current scripts.
- Does not require modifying OpenClaw internals.
- Avoids fragile WhatsApp session history.
- Easy to smoke test.

Potential implementation points:

- Update `setup-opencode-workspace.ps1` to create the durable state files.
- Update `prompt_templates\opencode\*.md` to require reading/updating state files.
- Update generated workspace `README.md` template to explain the memory files.
- Add maybe `new-project-checkpoint.ps1` or `write-project-checkpoint.ps1`.
- Update top-level `README.md` and bump version to `0.9`.
- Smoke test with a small project.

## Practical v1 Proposed File Contents

`CURRENT_STATE.md` should contain:

```markdown
# Current State

## Goal
Short project goal.

## Current Status
What exists now.

## Last Completed Task
What was last implemented or verified.

## Next Recommended Task
The next small step.

## Known Issues
Current blockers, bugs, or risks.

## Verification State
Last commands run and results.
```

`DECISIONS.md` should contain:

```markdown
# Decisions

| Date | Decision | Reason | Impact |
| --- | --- | --- | --- |
```

`TASKS.md` should contain:

```markdown
# Tasks

## Ready
- [ ] Next small task

## In Progress
- [ ] Current task

## Done
- [x] Completed task

## Blocked
- [ ] Blocked task and reason
```

`CHECKPOINTS.md` or `reports/checkpoints/*.md` should contain timestamped summaries:

```markdown
# Checkpoint YYYY-MM-DD HH:mm

## Summary
What changed.

## Files Changed
Important files.

## Verification
Commands and results.

## Next Step
Recommended next task.
```

## Suggested v1 Acceptance Criteria

After implementation:

1. Running `setup-opencode-workspace.ps1 -Project memory-smoke -Profile auto` creates:
   - `README.md`
   - `CURRENT_STATE.md`
   - `DECISIONS.md`
   - `TASKS.md`
   - `prompts\`
   - `reports\`

2. Prompt templates instruct OpenCode to read and update those files.

3. README documents:
   - why WhatsApp/OpenClaw chat is disposable
   - project files are durable memory
   - how to reset OpenClaw sessions safely
   - how to resume a project from files

4. Version bumps from `0.8` to `0.9`.

5. Smoke test:
   - create a workspace
   - run a small OpenCode task
   - verify state files exist
   - verify the generated project README includes exact run/test commands

## Recommended Future Roadmap

### v0.9: Practical File-Based Memory

Implement durable project-state files and update prompt templates.

### v1.0: Automated State Injection

Enhance `run-opencode.ps1` and `run-opencode-container.ps1` so they automatically prepend a compact state reminder to every prompt.

Example injected rule:

```text
Before work: read README.md, CURRENT_STATE.md, DECISIONS.md, TASKS.md.
After work: update CURRENT_STATE.md and TASKS.md.
```

Need to avoid making prompts too noisy or too large.

### v1.1: Checkpoint Automation

Add a helper script to create checkpoint summaries after each verified task.

Possible script:

`write-project-checkpoint.ps1`

### v1.2: Better Voice Accuracy

Upgrade Whisper from `base.en` to `small.en` or `medium.en`.

### v1.3: Session Hygiene

Add a regular maintenance helper:

- show active OpenClaw session sizes
- warn when a WhatsApp group session is near context overflow
- reset specific sessions safely

### v1.4: Optional Local Memory/RAG

Only later, evaluate a private local memory/search layer.

Do not start with this.

## Current Question To Continue From

We need to plan or implement Practical v1 file-based durable project memory.

The likely next implementation is:

- update `setup-opencode-workspace.ps1`
- update prompt templates under `prompt_templates\opencode`
- update `README.md`
- bump version to `0.9`
- run a smoke test workspace

Important: if still in Plan Mode, produce a decision-complete plan first. If execution is allowed, implement the v0.9 Practical File-Based Memory change.
```
