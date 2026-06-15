# Task 000: Stack Selection And Prompt Pack Plan

## Goal
Choose the best implementation stack for the requested app, website, service, CLI, or batch process, then create a small prompt-pack plan for local execution.

## Requirements
- Choose the simplest stack that satisfies the requirements.
- Prefer Java/Spring Boot with Gradle for backend services unless another stack is clearly better.
- For Java/Spring Boot, use Controller -> Service -> SubService -> DependencyClient.
- For websites/frontends, choose a mainstream stack and include build/test commands.
- For scripts, CLIs, and batch processes, choose a lightweight stack.
- Break work into small prompts that a local LLM can execute reliably.
- Keep each prompt focused on one component, class, package, route, or test slice.
- Treat README.md, CURRENT_STATE.md, DECISIONS.md, TASKS.md, and CHECKPOINTS.md as durable project memory.

## Output Files
- `prompts/000_project_manifest.md`
- `prompts/001_architecture.md`
- Additional numbered prompts for each focused implementation step.

## Prompt Pack Requirements
Every implementation prompt must include:
- Goal
- Files To Create Or Modify
- Requirements
- Architecture Constraints
- Verification
- Done Criteria
- State Update Requirements

Every implementation prompt must require the agent to:
- Read README.md, CURRENT_STATE.md, DECISIONS.md, and TASKS.md before changing files.
- Update CURRENT_STATE.md and TASKS.md after the task.
- Add durable decisions to DECISIONS.md.
- Confirm README.md has exact run and test commands.

## Verification
- Read the generated prompt files.
- Confirm no prompt asks for broad unrelated work.
- Confirm every prompt includes exact verification commands.

## Done Criteria
- Stack choice is explicit.
- Prompt pack is ordered and small.
- Verification commands match the chosen stack.
- Generated prompts preserve file-backed project memory.
