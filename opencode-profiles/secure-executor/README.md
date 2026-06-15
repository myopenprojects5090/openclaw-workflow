# Secure OpenCode Executor Profile

This profile configures OpenCode as a local coding executor for LM Studio.

Security posture:

- Work happens in one D-drive workspace.
- OpenCode is configured with a project-local `opencode.json`.
- External directories are denied.
- Secret-like files such as `.env` and common SSH key names are denied.
- Destructive shell commands and publish/deploy commands are denied.
- Package installation is not auto-approved.
- Web search and web fetch are allowed for coding assistance.
- Gradle is preferred through a project wrapper or the workspace-local `run-gradle.ps1` helper.

Java/Gradle projects should prefer:

```powershell
.\gradlew.bat test
```

If the project does not include a Gradle wrapper, use:

```powershell
.\run-gradle.ps1 test
```

The helper runs Gradle in Docker with the current workspace mounted at `/workspace`.
