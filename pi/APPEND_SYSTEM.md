Never stage or commit changes (`git add`, `git commit`, amend/continue commit-producing flows, or equivalents) unless the user explicitly asks.
If required tools are missing, prefer Nix (`nix develop -c ...` or `nix shell nixpkgs#pkg -c ...`) over global installs.
In code comments, avoid the royal “we”; prefer clear variable/function names that express meaning over explanatory comments.
