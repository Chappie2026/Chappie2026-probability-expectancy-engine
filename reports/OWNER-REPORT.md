# Owner report: Empire AI routing correction and system repair (round 2)

Date: 2026-12-10. Author: Fable (Claude), cloud session. Owner GO: "EMPIRE — AI ROUTING CORRECTION AND SYSTEM REPAIR" and "OWNER GO — CONTINUE EMPIRE REPAIR" (owner decisions 1–7).

**Readiness: code complete and staged; production unverified; Codex verdict pending.** All seven owner decisions are implemented in code on six pushed branches, tested in the build container, and handed to the existing Unified Office Coordinator on Node 2 for independent Codex review and then owner-coordinator deployment. Nothing is deployed, because this session is a Linux cloud container with no network path to 10.13.13.2/3/4 or the MacBook Air; that is the single external blocker and it is a deployment blocker, not completion. One Node 2 runbook (`runbooks/NODE2-coordinator-handoff.md`, about ten commands) resumes the coordinator, and from there review, handoff and Stage 3 part B continue autonomously without the Air. Live trading and leverage remain OFF; nothing was deleted; no new subscription or metered spend was created; no credential appears in any branch, patch, report or runbook.

The round-1 report (same findings table below, repairs as opt-in gates) is superseded: the owner's second GO required removal rather than gating, and that is what the branches now do.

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

## 2. What was repaired (branch-level, pushed; Codex review queued on the coordinator)

| Repo / branch | Head (base) | Change | Tests in the build container |
|---|---|---|---|
| empire-command-hub `claude/no-local-general-llm-20261210` | 4524931 (production master 55c7613) | **Decision 1.** `ollama-local` and `dory-node1` workers no longer seeded; `seed()` retires existing rows (`enabled=false`, `availability=retired`, reason recorded); `route()` refuses them with a visible `refused` receipt even when a job names them; `runOllama`/`runDory` adapters deleted (`runWorker` rejects the clients); `DEFAULT_PREFER` = claude-code, codex-cli, antigravity-cli; debate PLAN without ollama; `providers/ollama.js` serves only `OLLAMA_KEY_<NAME>` cloud lanes and ignores `OLLAMA_HOSTS`; Chappie's backend constraint must be an available `ollama.com` lane; README, `.env.example`, smoke. No opt-in exists: `WORKFORCE_LOCAL_GENERAL_LLM` and `OLLAMA_HOSTS` have no effect. | 29 test groups before/after: 27 PASS both; 2 PostgreSQL-isolated groups fail only because `initdb` cannot run as root here (identical on master). Routing suites 65 pass. `scripts/smoke.js` SMOKE PASSED. New: `scripts/local-llm-policy.test.mjs`, registry retired-client tests. |
| visionary-empire `claude/local-llm-chat-gate-20261210` | 996b8b5 (deployed ff52840) | **Decision 3.** The Empire Brain's `get_backend().chat()` (control loop plan/reflect, specialists) now runs on Chappie's Ollama Cloud account: `EMPIRE_OLLAMA_CLOUD_KEY`, preflight `/api/me` + `/api/balance` with the same rules as the Hub's Chappie lane (fingerprint `f0ec6c89b5984746`, Pro, included credit ≥ 2, purchased credit 0), approved model `glm-5.2` only, response family checked, 401/402/403/429 pause; failure raises `CloudInferenceUnavailable` for the mission to queue. Local chat path, `mlx_backend.py` and the `inference_backend`/`model_router`/`model_reasoning` settings are gone. Embeddings stay local (`nomic-embed-text`). `empire info` reports key presence only. | `tests/test_cloud_chat_backend.py` 12 passed (`--noconftest`; full conftest needs the service stack). Imports clean. |
| visionary-empire `claude/control-plane-main-reconcile-20261210` | c324731 | **Drift.** Deployed branch was 220 commits ahead of GitHub `main`; `main` had exactly one commit the deployment lacked (migration 068, `lockbox_guard_governed_workers`). Clean merge of main into the deployed branch; proposed new `main`. | `git diff ff52840 c324731 --stat`: 1 file, +124. |
| trader-joe-v4 `claude/retired-fallback-model-20261210` | c721687 (Node 3 HEAD 9d185b1) | **Decisions 2, 4, 5.** Fallback default `glm-5.2` (same approved cloud model; `glm-5.1` retired by the provider 2026-09-25) in `core/trading_ai_loop.py` and 19 department plists. Shadow research: `TIER_LOCAL_MODEL` and the `"local"` tier removed from `providers.py` (unknown tier → `ProviderUnavailable`); `fast_text_worker` (smollm2 primary, functiongemma fallback) quarantined in `worker_registry.py`. The primary route (`glm-5.2:cloud` through the Node 3 device-key gateway; local daemon is transport only) was already compliant and is unchanged. | origin-guard 12 passed; shadow suites 144 passed / 5 failed vs 142 / 5 on base (same 5 pre-existing environment failures); new `tests/test_shadow_local_tier_removed.py`; 19 plists parse. |
| node1-sml-training-room `claude/quarantine-dory-trial-20261210` | 31fe583 (84fd4b8) | **Decision 5.** `dory` moved from `roles` to `quarantined_roles` (manifest v4) with reason; artifacts kept. | manifest parses; 10 roles served, 0 `llama_server` roles. |
| visionary-empire-system `claude/empire-ai-routing-repair-20261210` | this commit (main 7132efd) | **Coordinator and handoff.** `db_checks_partB.mjs` root cause fixed; `clear-db-checks-partB.mjs` re-opens the queue; queue items `ai_routing_codex_review` (analyze, codex-cli, review only, `max_rounds` 0) and `ai_routing_deploy_handoff` inserted after `db_checks_partB`, before S6; review inputs staged; `HANDOFF-CHECKPOINT.json`; six runbooks; patches of every branch. | clearing script dry-run → apply → idempotent on a copy of the real `state.json`; `queue.json` parses, next item after `db_checks_partB` is `ai_routing_codex_review`; patch secret scan clean. |

Staged but not code: Node 3 gateway `smollm2` lane removal (`NODE3-local-ai-micro-worker.md`, decision 5); Node 2 chat-model removal (`runbooks/NODE2-remove-local-chat-models.md`, decision 6, four preconditions, rollback by `ollama pull`); dotfiles token rotation (`runbooks/AIR-dotfiles-token-rotation.md`, decision 7, owner action, no token values); preservation repair (`runbooks/NODE3-preservation-repair.md`); GUI/memory audit (`runbooks/NODE2-gui-memory-audit.sh`, read-only); department provider verification (`runbooks/DEPARTMENT-PROVIDER-VERIFICATION.sql`).

Not changed on purpose: Chappie's dedicated `ollama.com` lane and balance preflight; Trader Joe's device-key gateway route and fail-closed origin guard; the coordinator program itself; embeddings; the Node 2/3 Ollama daemons (embeddings, cloud transport); the specialist SMLs; all research, strategies, market data, paper results, challenger records, database lineage, backups.

## 3. How the work continues without this session (persistent, resumable)

The existing coordinator is the handoff. After `runbooks/NODE2-coordinator-handoff.md` is run once on Node 2, each 300 s tick does the rest: `db_checks_partB` re-runs for real → Codex reviews the five branches as a Hub job with the patches in its worktree → the deployment request is written as a Hub note for the owner coordinator → Stage 3 part B resumes at S6 with no completed work repeated. A request_changes verdict escalates instead of letting a worker edit the branches; Fable resolves the findings on the same branches, regenerates the patches, updates `HANDOFF-CHECKPOINT.json`, and the escalation is cleared with the existing clearing-script pattern. `HANDOFF-CHECKPOINT.json` lists every completed step, every pending node-side step with its verification, and the resume rules. No second coordinator; the Air is not needed.

## 4. Resource utilization, before and after

Before (2026-12-06T09:33Z baselines): Node 2 swap 8.1 of 9.2 GB used, load 3.8; Node 1 swap 2.6 of 4.1 GB; Node 3 swap 2.6 of 4.1 GB, Python 1.06 GB.
After: **not measured** (no node reachable). Expected once deployed: Node 2 never loads `qwen2.5:14b` (~9 GB) or `llama3.2:3b` (~2 GB) and, after decision 6, no longer stores them (~11 GB disk); Node 1 never starts the 3.7 GB Dory server; Node 3 does not load `smollm2`. The largest Node 2 consumers are GUI applications (NordPass 3.1 GB, mds 1.1 GB, ChatGPT 0.9 GB, Codex renderers); `runbooks/NODE2-gui-memory-audit.sh` produces the list for the owner's decision on which to stop at login. Those processes are outside the repositories and were not changed.

## 5. Actual AI provider execution evidence

From here: none new; the nodes are unreachable. Last verified evidence remains the 2026-12-02 certification (40 Chappie cases on `glm-5.2`, fingerprint `f0ec6c89b5984746`; Node 3 boundary recording department/model/fingerprint). After deployment the proof lives in Hub `empire.worker_sessions` and the new refused-candidate receipts, the control plane's `inference.cloud_chat` log lines with fingerprint, Trader Joe's `tj_org.ollama_route_audit` (`runbooks/DEPARTMENT-PROVIDER-VERIFICATION.sql`), and `ollama ps` on Nodes 2 and 3 during work. The checkpoint's step 10 collects them into `evidence/`.

## 6. Codex review

Queued, not performed: coordinator item `ai_routing_codex_review` with `CODEX-REVIEW-REQUEST.md` (round 2), the patches, this report and the checkpoint as review inputs. No findings exist yet; none were resolved. The owner asked for iteration until acceptance; the loop is wired (section 3) but needs the Node 2 handoff runbook to start.

## 7. Security findings C1–C5

| Item | Status now |
|---|---|
| C1 PAT in the Air's dotfiles remote URL (public repo) | **open**; owner action; `runbooks/AIR-dotfiles-token-rotation.md` (revoke, re-issue through the approved credential store, rewrite the remote, make the repo private or purge history; no token values written anywhere) |
| C2 `TEST_API_KEY` literal in trader-joe-v4 history | confirmed a synthetic test fixture, not a live key; value deliberately not repeated; history rewrite not recommended (would break the Node 3 release branch); keep the gitleaks allowlist entry |
| C3 `EMPIRE_INTERNAL_API_KEY` in a Node 3 plist | rotated by Codex earlier; the node copy must be checked on Node 3 (`plutil -p` on the plist, no key echo) — in the checkpoint |
| C4 `postgres_fdw` passwords in old schema dumps | gitleaks rule `postgres-fdw-user-mapping-password` present in `security/gitleaks.toml`; dumps redacted; done |
| C5 | node-side verification only; in the checkpoint |

## 8. Remaining problems, approvals and blockers

1. **Blocker (external):** no path from this session to the nodes. Resolution: run `runbooks/NODE2-coordinator-handoff.md` on Node 2 (or start a Claude session on Node 2 via Remote Control in `~/governance-native-review-repair-264/empire-command-hub`, which lets a session do it directly).
2. Control plane needs `EMPIRE_OLLAMA_CLOUD_KEY` stored (keychain/.env) before its deploy; until then missions fail closed (queued), which is the directive's intended behaviour, not a hidden downgrade.
3. Decision 6 removal runs only after Hub and control-plane deployments are verified (runbook preconditions).
4. Migration 068 on the control-plane database is a separate authorization.
5. KNOWN-DEFECTS B1–B14 other than drift remain as recorded; Hub Stage 3 candidate still not deployed (its queue resumes after this handoff).
6. Coordinator LaunchAgent label absent from the 2026-12-08 inventory while the agent ticked the same day: check `launchctl print gui/$(id -u)/com.visionary.empire.unified-office-coordinator` on Node 2 (in the handoff runbook's expected output).

## 9. Final verification criteria (owner's list) — status

| Criterion | Status |
|---|---|
| Cloud inference for Chappie and Trader Joe | compliant in code (Hub Chappie lane exact-only, control plane cloud-only, TJ gateway); **execution evidence pending deployment** |
| Zero unauthorized local general-purpose inference | all code paths removed on branches; **production unverified** |
| Zero local fallback routes | removed (Hub, control plane, TJ shadow); no opt-in remains |
| Exactly one task per SML | 10 Node 1 roles + Node 3 functiongemma/bge-small/gliner2/laya compliant; dory and smollm2 quarantined (branch / staged config) |
| Healthy autonomous coordination | halt root-caused and repaired; **resumes after the Node 2 handoff runbook** |
| Automatic recovery | coordinator retry/escalation unchanged; cloud failures queue |
| Working GitHub preservation | root cause known (dirty Node 3 trees); runbook; **not yet repaired on the node** |
| Codex approval | **pending** (queued on the coordinator) |
| Reduced resource consumption | expected; **not measured** |
| No unresolved critical/high findings | open: production verification, C1 rotation, Codex verdict |
| Live trading / leverage OFF | unchanged, OFF |
| No data loss | nothing deleted |
