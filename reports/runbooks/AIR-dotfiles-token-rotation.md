# Runbook: rotate the exposed GitHub token in the MacBook Air dotfiles remote (security finding C1; owner decision 7)

Facts (from the 2026-12-01 baseline, `docs/KNOWN-DEFECTS.md` C1): `~/dotfiles/.git/config` on the Air embeds a GitHub fine-grained personal access token in the `origin` URL; the `dotfiles` repository is public and contains an OpenClaw tunnel LaunchAgent. The token value is not in any Empire repository and must never be written into one, a log, a report or a Hub note.

Owner steps (the Air is the only place the file exists; `gh` cannot run on the Air, see B13):
1. On github.com → Settings → Developer settings → Fine-grained tokens: identify the token (compare its prefix with the one in the file, locally only) and **revoke** it. If it is still needed, create a new one with the minimum repository scope and store it only in the macOS keychain through `gh auth login` on Node 2/3 or the git credential helper on the Air (`git config --global credential.helper osxkeychain`).
2. On the Air: `cd ~/dotfiles && git remote set-url origin https://github.com/<owner>/dotfiles.git` (no token in the URL), then `git config --get remote.origin.url` must show no `@`.
3. Make the repository private (GitHub web UI → Settings → Danger zone → Change visibility), or remove the OpenClaw tunnel LaunchAgent from it if it must stay public.
4. Check the shell history and any backups of `.git/config` on the Air for the old URL (`grep -rl "ghp_\|github_pat_" ~/.zsh_history ~/.bash_history 2>/dev/null`), and clear those lines.
5. Record only: date, "C1 token revoked and remote rewritten", repository visibility. No token prefix, no new token.
