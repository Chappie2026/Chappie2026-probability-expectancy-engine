# Independent Codex review request: Empire AI routing correction and system repair (2026-12-10)

Reviewer: Codex (independent). Author: Fable, cloud session (no access to the Mac minis; every change is branch-level and staged). Please review each branch against the acceptance criteria below and record findings as `CODEX-REVIEW-<branch>.json` next to this file (schema: `{verdict: approve|request_changes, findings:[{severity, file, finding, fix}], notes}`), then the owner coordinator deploys through the existing gates.

| Repository | Branch | Commit | Base | Change |
|---|---|---|---|---|
| visionary-empire-system | `claude/empire-ai-routing-repair-20261210` | 32026d8 + this report | main 7132efd | coordinator halt repair (`db_checks_partB.mjs`, `clear-db-checks-partB.mjs`, runbook), reports |
| empire-command-hub | `claude/no-local-general-llm-20261210` | b2d0cf6 | master 55c7613 (production) | no local general-purpose LLM routing or fallback; tests |
| visionary-empire | `claude/local-llm-chat-gate-20261210` | d6c91d7 | ff52840 (deployed branch `node2-callback-audit-boundary-repair-20260912`) | `OllamaBackend.chat()` refused unless `EMPIRE_LOCAL_LLM_CHAT_ALLOWED=true`; test |
| trader-joe-v4 | `claude/retired-fallback-model-20261210` | 6a4e5fe | 9d185b1 (`release/tj-node3-20260829`, Node 3 HEAD) | retired `glm-5.1` fallback default → `glm-5.2` (same approved cloud model) in `core/trading_ai_loop.py` and 19 plists |
| node1-sml-training-room | `claude/quarantine-dory-trial-20261210` | 31fe583 | 84fd4b8 | Dory 4B role moved to `quarantined_roles` |

## Acceptance criteria to verify
1. No code path can select a local general-purpose model automatically: Hub `registry.route()` (ollama, dory-node1), `debate.PLAN`, `providers/ollama.js` default lane, `tjPersonas.pickBackend` (already exact-only on master), `server/ai/registry.js` Chappie `pick()` (already exact-only), control-plane `get_backend().chat()`.
2. Cloud unavailability queues or skips, never substitutes: Hub optional steps return `skipped`, required steps throw `noWorker` (job waits/resumes), control loop receives `LocalInferenceDisabled`.
3. Embedding paths (nomic-embed-text, bge-small) are untouched.
4. Trader Joe: fallback is the same approved cloud model; no local model anywhere in the department route; live trading and leverage remain OFF (`TJ_PAPER_ONLY=true`, `TJ_LIVE_MONEY_ENABLED=false`, `LEVERAGE_ENABLED=false` unchanged).
5. Coordinator repair re-runs `db_checks_partB` for real on Node 2 and the queue advances to `stage3_partB_S6_controls`.
6. Nothing deleted: Dory artifacts, Node 2 models, failed receipts (kept under `state.superseded`).

## Deployment notes for the owner coordinator (after approval)
- Hub: the live `.env` on Node 2 must not set `OLLAMA_HOSTS=node2=...` (the old `.env.example` value) or the local lane reappears; leave `WORKFORCE_LOCAL_GENERAL_LLM` unset. Restart via the existing Hub deployment path only. Optional, not required: `UPDATE empire.workers SET enabled=false WHERE client IN ('ollama','dory-node1')` for visibility in the UI.
- Control plane: deploy through the deployment engine; `EMPIRE_LOCAL_LLM_CHAT_ALLOWED` must stay unset. Confirm first whether any production mission currently depends on `chat()` (a2a `run_mission` → control loop → specialists); if it does, those missions will fail closed until the brain's reasoning is routed to Chappie's approved cloud account, which is the intended outcome of the directive, not a regression to hide.
- Trader Joe plists: install through the Node 3 deployment path (`deployment/launchd/...` → `~/Library/LaunchAgents`), then `launchctl kickstart -k` each department agent; verify `tj_org.ollama_route_audit` shows only `glm-5.2:cloud`.
- Node 1: restart `com.visionary.node1.sml-serve`; `GET /roles` must not list `dory`, `GET /health` must report `manifest_version 4`.

## Tests run by the author (Linux build container, Node 22, Python 3)
- Hub: 29 groups of `npm test` run separately before and after; 27 PASS both times; the two PostgreSQL-isolated groups (`paper-postgres`, `muse-correlation-postgres`) fail identically before and after because `initdb` refuses to run as root in the container. New: `registry.test.js` policy cases, `scripts/local-llm-policy.test.mjs`.
- visionary-empire: `tests/test_local_llm_chat_gate.py` 4 passed (`--noconftest`; the full conftest needs the service stack).
- trader-joe-v4: `tests/test_trading_origin_enforcement.py` 12 passed; `tests/test_discovery_routing.py` cannot run off macOS (`/Volumes`). All 19 plists parse (`plistlib`).
- node1: manifest parses; 10 roles served, 0 `llama_server` roles.
- coordinator script: syntax check, usage exit 2, resolve-only path check, clearing script dry-run/apply/idempotence on a copy of the preserved `state.json`.
