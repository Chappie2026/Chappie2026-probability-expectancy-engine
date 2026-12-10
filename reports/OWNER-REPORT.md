# Owner report: Empire AI routing correction and system repair

Date: 2026-12-10. Author: Fable (Claude), cloud session. Owner GO: "EMPIRE — AI ROUTING CORRECTION AND SYSTEM REPAIR".

**Readiness: NOT YET. Repairs are implemented, tested in the build container and pushed on five branches, but nothing is deployed and the running system is unverified.** This session ran in a Linux cloud container with no path to the three Mac minis or the MacBook Air (the Remote Control folders on the owner's computer are not available to cloud sessions). Everything below that touches a node is staged for the owner coordinator, with Codex review requested first. Live trading and leverage remain OFF; no model, research, data or backup was deleted; no new subscription or metered spend was created.

## 1. What was found broken, and why

| # | Finding | Severity | Root cause | Evidence |
|---|---|---|---|---|
| 1 | **Unified Office Coordinator halted since 2026-12-08T10:12Z.** The whole Stage 3 part B queue (S6 controls, S7 remote workers, S8 research, certification, deploy handoff, final report) has been idle for two days. | High | `jobs/db_checks_partB.mjs` needed a third argument (result file) that `coordinator/queue.json` never passed; it crashed in `writeFileSync(undefined)` **after all four PostgreSQL checks had passed**. The coordinator recorded FAIL, opened escalation `db_checks_partB-fail`, and by design refuses to advance while an escalation is open. | `coordinator/state.json` (escalation text shows `PASS step_token_persist_resolve_revoke`, `PASS schedule_due_and_occurrence_order_guard`, then the TypeError at `db_checks_partB.mjs:53`); `queue.json` passes 2 args. |
| 2 | **Hub could route work to the local general-purpose model.** `ollama-local@` (llama3.2:3b on Node 2) was in `DEFAULT_PREFER` as the automatic fallback for classify/summarize/review; the research debate preferred it as last fallback; a "Local · node2" chat lane existed by default; `dory-node1` (4B general model) could be named by jobs. | High (directive) | Design predates the directive. | `server/workforce/registry.js` 231, `debate.js` 23-24, `server/ai/providers/ollama.js` 8, `.env.example`. Chappie's own `pick()` and Trader Joe's `pickBackend()` were already exact-only on master (good). |
| 3 | **Control plane brain defaults to local models.** `empire/config/settings.py` defaults `qwen2.5:14b`/`llama3.2:3b` on `localhost:11434`; `control_loop.plan/reflect` and `specialists.researcher/security` call `get_backend().chat()`; `a2a_server` → `supervisor.dispatch` → `run_mission` reaches them. | High (directive) | Same. Whether production missions currently traverse this path is **unverified** (the a2a LaunchDaemon exists on Node 2; traffic unknown). | `empire/inference/ollama_backend.py`, `empire/brain/control_loop.py` 99/374, `specialists.py` 201/226. |
| 4 | **Trader Joe fallback named a retired model.** `TJ_OLLAMA_A_FALLBACK` defaulted to `ollama-cloud/glm-5.1` in `core/trading_ai_loop.py` and in 19 department plists; the provider retired `glm-5.1:cloud` on 2026-09-25 (HTTP 410), so the fallback could never answer. Primary route (`glm-5.2:cloud` through the device-key gateway) is compliant. | Medium (reliability, not a downgrade) | Stale defaults; discovery/research launchers had already been fixed. | `trading_ai_loop.py` 52, `deployment/launchd/*/*.plist`, `runtime/start-discovery.sh` comment. |
| 5 | **Noncompliant local SMLs.** Node 1 `dory` role (general-purpose 4B reviewer, on-demand) and Node 3 gateway lane `smollm2:360m` "summaries, classification, tickets" (three tasks). The ten Node 1 LoRA roles, Node 3 functiongemma/bge-small/gliner2/laya and all embedding models are single-task. | Medium | Trial/experimental roles kept after their trials. | `SML-AUDIT.md`. |
| 6 | **Preservation stale and partial.** `preservation/status.json`: `stale:true`, `alert:true`, `last_success_at:null`, recovery readiness DEGRADED; Trader Joe runtime has 16 dirty + 14 untracked files on Node 3 not preserved; visionary-task-canvas-r1 5 dirty files. | Medium | Node 3 working trees modified by other workers and never committed. | `preservation/status.json`, `inventory-latest.json`. |
| 7 | **Deployment drift.** Hub production master 55c7613 vs Stage 3 candidate `empire/build-376ae455` @ e9bf540 (29 files, +3655/-98) not deployed; control plane 219 commits ahead of GitHub `main`; paper engine runs from a non-git release dir (84-file diff). | Medium | Known (KNOWN-DEFECTS B6-B9); unchanged. | `docs/KNOWN-DEFECTS.md`. |
| 8 | **Security items still open** (from the 2026-12-01 baseline, not re-verified): PAT in the Air's dotfiles remote URL (public repo), `TEST_API_KEY` string in trader-joe-v4 history, `EMPIRE_INTERNAL_API_KEY` in a Node 3 plist (rotated by Codex; node copy unverified), `postgres_fdw` passwords in old schema dumps (redacted). | High (C1) / Medium | – | `docs/KNOWN-DEFECTS.md` §C. |
| 9 | **Hardware pressure.** 2026-12-06 baselines: Node 2 swap 8084/9216 MB, load 3.77, top RSS NordPass Helper 3.1 GB, mds 1.1 GB, ChatGPT 0.9 GB plus Codex renderers; Node 1 swap 2605/4096 MB; Node 3 swap 2628/4096 MB, Python 1.06 GB. | Medium | GUI applications on Node 2 consume more RAM than the Empire services. | `reports/unified-office-20261206/baselines/`. |
| 10 | Coordinator LaunchAgent label `com.visionary.empire.unified-office-coordinator` is absent from the 2026-12-08T04:32Z Node 2 user launchd inventory although the agent ticked at 10:12Z the same day. | Low (needs a look) | Either the inventory's launchd view misses the GUI domain or the agent was loaded by hand. | `preservation/inventory-latest.json`. |

## 2. What was repaired (branch-level, pushed, Codex review requested)

| Repo / branch | Commit | Change | Tests |
|---|---|---|---|
| visionary-empire-system `claude/empire-ai-routing-repair-20261210` | 32026d8 | `db_checks_partB.mjs`: result path defaults beside the script, arguments validated before `pg` loads, result dir checked writable. New `clear-db-checks-partB.mjs` (dry-run/apply, backup, escalation cleared with reason, failed receipt kept under `superseded`, ledger entry). `RUNBOOK-clear-db-checks-partB.md` for Node 2. | syntax check; usage exit 2; path resolution; clearing script dry-run → apply → idempotent on a copy of the real `state.json`: next queue item resolves to `db_checks_partB`, no open escalations. |
| empire-command-hub `claude/no-local-general-llm-20261210` | b2d0cf6 (base = production 55c7613) | `registry.route()`: `ollama` and `dory-node1` refused unless `WORKFORCE_LOCAL_GENERAL_LLM=allow`, refusal visible in candidates; `ollama` removed from `DEFAULT_PREFER`; debate no longer prefers ollama; no default local chat lane (`OLLAMA_HOSTS` must name it); report header fixed; `.env.example` corrected. | 29 test groups before/after: 27 PASS both; 2 PostgreSQL-isolated groups fail only because `initdb` cannot run as root in the container (identical before/after). New policy tests pass (45 assertions across 6 routing files). |
| visionary-empire `claude/local-llm-chat-gate-20261210` | d6c91d7 (base = deployed ff52840) | `OllamaBackend.chat()` raises `LocalInferenceDisabled` unless `local_llm_chat_allowed` (env `EMPIRE_LOCAL_LLM_CHAT_ALLOWED=true`); embeddings unchanged. | `tests/test_local_llm_chat_gate.py` 4 passed (`--noconftest`). |
| trader-joe-v4 `claude/retired-fallback-model-20261210` | 6a4e5fe (base = Node 3 HEAD 9d185b1) | fallback default `glm-5.2` (same approved cloud model) in `trading_ai_loop.py` and 19 plists. | origin-guard tests 12 passed; plists parse; `test_discovery_routing.py` needs macOS. |
| node1-sml-training-room `claude/quarantine-dory-trial-20261210` | 31fe583 | `dory` moved from `roles` to `quarantined_roles` (manifest v4); artifacts untouched. | manifest parses: 10 roles served, 0 `llama_server` roles. |

Disabled: automatic local LLM fallbacks (Hub), local chat lane (Hub), local brain chat (control plane, once deployed). Quarantined: Node 1 `dory`. Staged to disable: Node 3 `smollm2` lane (`NODE3-local-ai-micro-worker.md`). Improved: coordinator script robustness, receipts that show a step waited rather than downgraded, honest `.env.example`.

Not changed on purpose: Chappie's dedicated `ollama.com` lane and account/balance preflight; Trader Joe's device-key gateway route and fail-closed origin guard; the coordinator program and queue; embeddings (`nomic-embed-text`, `bge-small`); the Node 2/3 Ollama daemons (needed for embeddings and as the Trader Joe cloud gateway); all research, strategies, market data, paper results, challenger records and database lineage.

## 3. Resource utilization, before and after

Before (2026-12-06T09:33Z baselines): Node 2 swap 8.1 of 9.2 GB used, load 3.8; Node 1 swap 2.6 of 4.1 GB; Node 3 swap 2.6 of 4.1 GB, Python 1.06 GB.
After: **not measured**; no node was reachable. Expected once deployed: Node 2 never loads `qwen2.5:14b` (~9 GB) or `llama3.2:3b` (~2 GB) for chat; Node 1 never starts the 3.7 GB Dory server; Node 3 does not load `smollm2`. The largest Node 2 consumers are GUI applications (NordPass, ChatGPT, Codex renderers, mail), which the directive's "minimize RAM" goal points at next; they are outside these repositories.

## 4. Actual AI provider execution evidence

From here: none new. The most recent verified evidence is the 2026-12-02 certification: 40 Chappie conversation cases answered upstream by `glm-5.2` on the dedicated Ollama Pro account (fingerprint `f0ec6c89b5984746`, direct `ollama.com`), and the Node 3 boundary recording department, model, account fingerprint and tokens per call. That report also states the Empire-wide historical cloud/local ratio is **UNKNOWN**. After deployment, the Hub's `empire.worker_sessions` (provider, model per step), the refused-candidate receipts added by this change, and Trader Joe's `tj_org.ollama_route_audit` are the places to read the proof.

## 5. Codex review

Requested, not yet performed: `CODEX-REVIEW-REQUEST.md` lists branches, acceptance criteria, deployment notes and the author's test record; `hub-note-codex-review.json` is the payload for `POST /api/workforce/notes` on Node 2 so the request appears in the Hub. No findings exist yet; none were resolved.

## 6. Remaining problems and approvals needed

Owner / owner-coordinator actions, in order:
1. Deploy nothing until Codex reviews the five branches.
2. Node 2: run the coordinator runbook (copy repaired script, run `clear-db-checks-partB.mjs --apply` between ticks); confirm `script db_checks_partB PASS` and that S6 is admitted. Confirm the coordinator agent's launchd state (finding 10).
3. Node 2 Hub: deploy branch through the Hub deployment path with `.env` `OLLAMA_HOSTS` empty and `WORKFORCE_LOCAL_GENERAL_LLM` unset; then check `ollama ps` shows no chat model loaded during a job.
4. Node 2 control plane: deploy via the deployment engine; first confirm whether any live mission depends on the brain's local `chat()`; if so, it will now fail closed until Chappie's cloud account is wired into the brain (this is new work, not in these branches).
5. Node 3: install the plists via the Node 3 deployment path; apply the gateway lane change; verify `tj_org.ollama_route_audit` shows only `glm-5.2:cloud`; settle the 18791/8742 port question; commit or archive the 16 dirty Trader Joe files so preservation can succeed.
6. Node 1: restart sml-serve; `GET /roles` must omit `dory`.
7. **Authorization decisions:** delete `llama3.2:3b` and `qwen2.5:14b` from Node 2's Ollama store (~11 GB, deletion); rotate the dotfiles PAT and make that repo private; whether the research `multi_agent_shadow` local tier should be removed from the code.
8. Still open and unchanged: KNOWN-DEFECTS B1-B14 and C1-C5; preservation `stale/alert`; Hub Stage 3 candidate not deployed; control plane branch/pin drift.

To let a future session act directly on the nodes, start it on Node 2 itself: open the Claude Desktop app there, or run `claude remote-control` in `~/governance-native-review-repair-264/empire-command-hub`; that folder then appears in the Claude Code app and a session can attach to it.

## 7. Acceptance criteria status

| Criterion | Status |
|---|---|
| Zero unauthorized local general-purpose LLM execution | code closed on branches; **unverified in production** |
| Zero unauthorized automatic local fallbacks | same |
| Every local SML single-task | Node 1 dory quarantined (branch); Node 3 smollm2 lane staged; rest compliant |
| Chappie and Trader Joe on their intended cloud providers | compliant in code (Chappie exact-only on master; TJ device-key gateway); last execution evidence 2026-12-02 |
| Departments operational | Trader Joe agents present in inventory; output not inspected |
| Reliable inter-node comms, autonomous coordination and recovery | coordinator halted since 12-08; repair staged |
| No MacBook Air dependency | preservation and coordinator run on Node 2; Air shutdown test still untested (12-02 report) |
| No live trading / leverage | OFF, unchanged |
| No data loss | nothing deleted |
| No unresolved critical/high findings | open: production verification, C1 PAT, deployment of all five branches |
