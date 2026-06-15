# Task 010: Spring Boot Component

## Goal
Implement one focused Spring Boot component using the project architecture.

## Architecture
- Controller classes call Service classes.
- Service classes call SubService classes.
- SubService classes call DependencyClient classes.
- DependencyClient classes isolate external system access.
- DTOs stay separate from persistence/domain objects.

## Files To Create Or Modify
- Replace this list with the exact Java files.
- Replace this list with the exact test files.
- README.md if run or test commands change.

## Requirements
- Before changing files, read README.md, CURRENT_STATE.md, DECISIONS.md, and TASKS.md.
- Keep the task small enough for one local agent run.
- Do not mix controller, service, subservice, and client responsibilities in one class.
- Add or update tests for the component.
- Prefer constructor injection.
- Keep public methods small and named after behavior.
- Do not introduce external dependencies unless the prompt explicitly asks for them.
- After the task, update CURRENT_STATE.md and TASKS.md. Add durable architecture decisions to DECISIONS.md.

## Verification
- Run `.\gradlew.bat test` if a Gradle wrapper exists.
- Otherwise run `.\run-gradle.ps1 test`.
- Confirm README.md includes exact test and run commands.

## Done Criteria
- The requested classes exist.
- Tests pass.
- Responsibilities follow Controller -> Service -> SubService -> DependencyClient.
- README.md documents exact commands when changed.
- CURRENT_STATE.md and TASKS.md reflect the completed work and next step.
