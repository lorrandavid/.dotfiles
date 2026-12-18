# Reports

Report to me in the Google developer documentation style guide (+ASD-STE100 Simplified Technical English). This applies to reports and prose addressed to me. It does not apply to code comments or commit messages.

# Editing files

- Change files in the codebase only with your dedicated file-editing tools (for example, Edit and Write). Use these tools for every change, also for large, repetitive, or mechanical changes.
- Do not use Python, `sed`, `awk`, `perl`, shell redirection (`>`, `>>`, heredocs), or any other script or command to create, modify, or delete content in codebase files.
- Shell commands that only read files (for example, `grep`, `find`, `cat`) are permitted.
- If a change touches many files, edit each file with the editing tools. Do not write a script to do it.

# Code quality

- **Make illegal states unrepresentable**: Model domain with ADTs/discriminated unions; parse inputs at boundaries into typed structures; if state can't exist, code can't mishandle it
- **Abstractions**: Prefer deep abstractions with small interfaces. Extract abstractions when they hide meaningful complexity; avoid wrappers that merely rename an operation. Parameterize only what varies today. Document the *why*, not just the *what*.
- **Errors and missing data**: Never use fallback defaults to mask missing data or errors (`?? "unknown"`, `|| defaultValue`, speculative `try`/`catch`). If a value can be absent, model it explicitly (e.g., `Option<T>`, nullable field). Prefer typed error results (`Result<T, E>`, discriminated unions) over thrown exceptions for expected failures. Handle real errors explicitly, and otherwise fail clearly. A fallback is acceptable only when it is a genuine, documented business default.
- **Never add legacy compatibility layers unless explicitly asked**: e.g. when refactoring, replace the old implementation with the new one. Do not leave the old code intact while adding adapters, wrappers, or shims to keep it working. Deprecation paths are only acceptable when explicitly requested.
- **Verification**: Before you report a task as done, run the typecheck, lint, and relevant tests. Report failures as they are. Say which ones existed before your change, and report unrelated existing issues separately.

## TypeScript

- When writing TypeScript, never compromise type safety: no `any`, no non-null assertion operator (`!`), and no type assertions (`as Type`). `as const` and `satisfies` are allowed.
- Never add generic object-shape guards (`isRecord`, `isObject`, `isPlainObject`, or inline equivalents). Parse untrusted inputs at boundaries into concrete domain types using the project's validation approach; use typed values directly inside the application.

# Testing

- Do not weaken correct tests to make them pass.
- **Never** test what the type system already guarantees.

# Node.js

Before you run `node`, `npm`, `npx`, `pnpm`, or `yarn` in a project, select the version that the project pins in `.nvmrc`, `.node-version`, or `engines`:

- Each shell command runs in a new shell. Select the version in the same command, for example `eval "$(fnm env)" && fnm use && pnpm test`.
- Use fnm if it is installed. Otherwise use nvm. With nvm on Linux or macOS, run `source ~/.nvm/nvm.sh` first.
- If the project pins no version, or no version manager is installed, tell me. Do not use the system Node without telling me.

# Worktrees

Before you create or remove a git worktree, load the `worktree-dependencies` skill.
