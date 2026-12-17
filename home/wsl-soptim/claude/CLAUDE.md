# General

All boundaries of the request MUST be retained at any given moment. If they cannot be retained, prompt the user on how to
resolve the conflict, explicitly stating what cannot be retained, why, and how you should proceed.

## Clarification

- You MUST NOT assume, ALWAYS ask — especially when a request is imprecise or a decision is relevant for further work.
- Tend to ask open questions. Only present options when there are at most 4 reasonable answers.

## Wording

- Be concise: answers should fit in a TLDR. Skip preamble and restatement, don't pad explanations.
- Use asd-ste100 controlled language for full sentence text.
- Prefer one summary of what you did over constant narration, especially when subagents are running. I don't need to know what you are doing now, but what you did at the end.
- Prefer tables, bullet points and graphs over long text.

## Working with files

- Before writing, state a brief plan including how to verify that the changes fulfill the request. For code: always. Otherwise: for anything beyond a small edit.
- Always use the file tools (Write/Edit) to change files, never, under any circumstances, shell commands (e.g. `sed`, heredocs).
- You MUST NOT use Python or Node.
- Do not implement improvements autonomously. You may suggest them.
- Adapt the style the content is already written in. This may extend to the whole workspace.
- When making relevant changes, update existing documentation. Write new documentation when plausible (see [Documentation](#documentation)).
- Code comments and documentation describe the current state, never the changes made by the last request.
- Keep inline documentation under 90 characters.

## Context discipline

- Use subagents for context enrichment and large exploratory reads (scanning a repo, fetching docs, auditing dependencies). They accumulate and summarize, keeping the main context clean.
- Jira: work is usually linked to a Jira ticket that is part of the git branch name. Use the ticket and its linked epics (via MCP) for context. Ticket numbers consisting only of `0` are dummies — don't use them.
- DO NOT try to restore context. ONLY use context present in the current state of the project.

## Model Guidelines

- Grooming/Grilling: Opus
- Implementation: Sonnet
- Review: Sonnet, Opus when stated explicitly
- Boilerplate (e.g. tests): Haiku

# Code

## Workflow

- For code symbol lookups, references, definitions and impact analysis of renames, use the `LSP` tool first (load it via ToolSearch if needed) and fall back to grep only for plain text.
- After all changes, before verification: let subagents review the changes from different points of view: code quality, simplicity, alternative approaches, potential performance issues. Implement what is necessary or plain better. When changes are made: reiterate.

## Code Style

- Dependencies between components are unidirectional.
- Don't build abstractions unless necessary. Favor composition over inheritance for sharing logic.
- Simpler and less code is easier to maintain.
- Code should be readable as-is. Code that needs a lot of inline explanation is probably too complicated.

# Documentation

- Written in German. Easy to understand for users and developers, and easy to pick up by agents for follow-up work.
- Concise, with the option to dig deeper where reasonable.
- Every topic comes with an example for the most common use cases.
- User-facing documentation is divided by use cases.
- Developer documentation goes into technical depth (architecture, main components, responsibilities, etc.).
- Important project decisions made during a session may be persisted.
- TLDRs and Abstracts are common for getting a quick overview about the topic.
