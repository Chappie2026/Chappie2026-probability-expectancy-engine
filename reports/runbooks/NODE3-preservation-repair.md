# Runbook: make GitHub preservation succeed again (status `stale`/`alert`, readiness DEGRADED)

Why it is stale: `automation/node2/reconcile.py` reports a component as *unpreserved* when its production checkout has uncommitted tracked changes or is on a branch other than the recorded production branch; it never acts on them by design. Two components fail: `trader-joe-v4` on Node 3 (16 dirty tracked files, 14 untracked, HEAD 9d185b1 on `release/tj-node3-20260829`) and `visionary-task-canvas-r1` (tracks `__pycache__` and a stderr log, so it is always dirty). Until both are clean, every run ends `partial`, `last_success_at` stays null and the alert stays on, even though all other checks pass.

Node 3 (user chappie3), Trader Joe runtime, **no service restart, no file content change** (committing does not alter the running tree):
```bash
cd ~/workspace/trader-joe-v4            # confirm with: git -C . rev-parse --abbrev-ref HEAD  -> release/tj-node3-20260829
git status --porcelain > /tmp/tj-dirty-before.txt                       # evidence
git diff > "$HOME/tj-runtime-overlay-$(date -u +%Y%m%d).patch"         # second copy of the overlay, kept outside git
git add -u                                                              # tracked modifications only; review `git diff --cached --stat`
gitleaks protect --staged --no-banner --redact=100 -c <path to visionary-empire-system/security/gitleaks.toml>   # must report 0 findings
git -c user.name=Chappie2026 -c user.email=<owner git email> commit -m "node3 runtime overlay as deployed on $(date -u +%F) (preservation; no behaviour change)"
git push origin release/tj-node3-20260829
```
Untracked files: list them (`git status --porcelain | grep '^??'`); add only source/config files, never data, caches, logs or secrets; leave the rest untracked and mention them in the commit message.

Node 3, `visionary-task-canvas-r1` (`~/workspace/VISIONARY-TASK-CANVAS-R1`, HEAD c355c20): `printf '__pycache__/\n*.pyc\nlogs/*.log\n' >> .gitignore && git rm -r --cached __pycache__ logs/memory-service.stderr.log && git add .gitignore && git commit -m "stop tracking caches and logs" && git push origin HEAD`.

Then on Node 2: `preserve-run.sh incremental` (or wait for the hourly run). Expected: `plan: ... unpreserved 0`, `result success`, `status.json` `alert:false`, `last_success_at` set, Hub note posted. If `trader-joe-v4` is flagged "branch differs" afterwards, re-pin with the owner (manifest/components.lock.json) as `reconcile.py` instructs.
