# Node 2 runbook: resume the Unified Office Coordinator with the AI-routing review and deployment handoff

Owner GO 2026-12-10 ("CONTINUE EMPIRE REPAIR"). This is the only node-side step Fable needs a human or the owner coordinator to perform; everything after it runs through the existing coordinator LaunchAgent (every 300 s). No second coordinator is created. The MacBook Air is not involved.

Preconditions: branch `claude/empire-ai-routing-repair-20261210` of visionary-empire-system fetched into the preservation checkout (`PRES`), no coordinator tick in flight (`tail -2 $LAW/coordinator/coordinator.log` shows the last tick finished).

```sh
LAW=~/governance-native-review-repair-264/law-001/unified-office-implementation-20261206
PRES=/Volumes/CHAPPIE-T7-NODE2/Empire/preservation/visionary-empire-system
SRC="$PRES/reports/unified-office-20261206"
git -C "$PRES" fetch origin claude/empire-ai-routing-repair-20261210 && git -C "$PRES" checkout claude/empire-ai-routing-repair-20261210

# 1. coordinator halt repair (RUNBOOK-clear-db-checks-partB.md, unchanged)
cp "$LAW/db_checks_partB.mjs" "$LAW/db_checks_partB.mjs.bak-$(date -u +%Y%m%dT%H%M%SZ)"
cp "$SRC/jobs/db_checks_partB.mjs" "$LAW/db_checks_partB.mjs"
cp "$SRC/coordinator/clear-db-checks-partB.mjs" "$LAW/coordinator/"

# 2. new queue items and their inputs (queue.json is read on every tick; the backup is the rollback)
cp "$LAW/coordinator/queue.json" "$LAW/coordinator/queue.json.bak-$(date -u +%Y%m%dT%H%M%SZ)"
cp "$SRC/coordinator/queue.json" "$LAW/coordinator/queue.json"
cp "$SRC/jobs/job-ai-routing-review-goal.md" "$SRC/jobs/ai-routing-deploy-request.md" "$LAW/"
rm -rf "$LAW/ai-routing-review-inputs" && cp -R "$SRC/jobs/ai-routing-review-inputs" "$LAW/ai-routing-review-inputs"
node -e 'JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")); console.log("queue.json ok")' "$LAW/coordinator/queue.json"

# 3. clear the stale escalation (dry run first, then apply between ticks)
node "$LAW/coordinator/clear-db-checks-partB.mjs" "$LAW/coordinator"
node "$LAW/coordinator/clear-db-checks-partB.mjs" "$LAW/coordinator" --apply
```

Expected over the next ticks (watch `$LAW/coordinator/coordinator.log` and `GO_BINDING.json`):
1. `script db_checks_partB PASS` and `$LAW/DB_CHECKS_PARTB_RESULT.json` written.
2. `ai_routing_codex_review admitted`: a Hub job (kind analyze, codex-cli) whose worktree `review-input/` holds `CODEX-REVIEW-REQUEST.md`, the patches, `HANDOFF-CHECKPOINT.json`. Its review summary starts `AI-ROUTING REVIEW VERDICT: ...`. `max_rounds` is 0: a request_changes verdict escalates (`ai_routing_codex_review-rounds`) instead of letting a worker edit code; Fable resolves the findings on the branches and the owner clears the escalation (the clearing script is the template).
3. `handoff ai_routing_deploy_handoff note <id>`: the deployment request appears in the Hub notes for the owner coordinator.
4. `stage3_partB_S6_controls admitted`: Stage 3 part B resumes where it stopped (no completed work is repeated; `state.completed` still holds `stage3_partB_half1`).

Rollback: restore `queue.json.bak-*`, `db_checks_partB.mjs.bak-*` and `coordinator/state.json.bak-*` (written by the clearing script); remove `$LAW/ai-routing-review-inputs`.
