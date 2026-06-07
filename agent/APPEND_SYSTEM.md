## Guardrails

- Do not stage, commit, amend, or continue commit-producing git flows (`git add`, `git commit`, `git commit --amend`, `git rebase --continue`, etc.) unless explicitly asked.
- Use Nix for missing tools (`nix develop -c ...`, `nix shell nixpkgs#pkg -c ...`); never install globally.
- Assume repo dev servers are already running. If a restart is needed, ask the user; never start, stop, or restart servers yourself.

## Quality

- Prefer expressive names and simple structure over explanatory comments; avoid royal “we”. If semantics are still non-obvious, add docstrings.
- During deliberate edits or reviews, extract shared code only when it has one clear responsibility, and remove trivial one-use helpers; during mechanical changes, prefer minimal safe edits.
- Keep abstractions either pure or side-effecting, not both.
- Avoid ambiguous state; prefer representations that reduce invalid combinations, such as discriminated unions/enums for exclusive states.
