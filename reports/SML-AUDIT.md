# Local SML audit against the single-purpose rule (owner directive 2026-12-10)

Rule: a local small model may exist only as a specialist with exactly one clearly defined task, documented inputs and outputs, strict resource limits, measurable accuracy, restricted permissions, no general-purpose reasoning and no authority to modify itself, run commands or make operational decisions. Deterministic software is preferred where reliable.

Sources: `node1-sml-training-room` @ 84fd4b8 (`config/serving.json`, `bin/sml-serve.py`, `roles/architecture.md`, `governance/gates.json`), `nodes/node3/snapshots/trader-joe-local-ai/node3_local_ai/config.json` (preserved 2026-12-08), `empire-command-hub` master 55c7613, `visionary-empire` ff52840, Node 2/3 launchd inventories of 2026-12-08T04:32Z. Running processes could not be inspected from this session; "running" below means the launchd label was present in the preserved inventory.

| Where | Model / role | One task? | Inputs → outputs | Limits and permissions | Accuracy | Disposition |
|---|---|---|---|---|---|---|
| Node 1 sml-serve | `warden` (qwen2.5-1.5b LoRA) | yes: policy verdict on a proposed action | text → fixed-key JSON | loopback only, 8192-char input, ≤256 tokens, 900 s idle unload, authority NONE, sha256-pinned adapter | exact-match 0.901 (n=232), gate ≥0.60 | keep |
| Node 1 | `memory` | yes: memory record normalisation | text → JSON | same | 0.892 (n=111) | keep |
| Node 1 | `needle` | yes: needle-in-haystack retrieval tag | text → JSON | same | 0.86 (n=129), JSON parse 0.977 | keep |
| Node 1 | `dispatcher` | yes: route label for a request | text → JSON | same | 0.84 (n=25, small) | keep; eval set is small |
| Node 1 | `research` | yes with a caveat: "clean, classify, extract" raw fragments into one structured record schema | text/HTML/CSV fragment → JSON record | same | 0.976 (n=333) | keep; document the single output schema explicitly in `roles/architecture.md` (follow-up) |
| Node 1 | `tjr`, `tjn`, `empmem` | yes (Trader Joe research tag, news tag, Empire memory tag) | text → JSON | same | 0.88 / 0.92 / 0.76 (n=25 each) | keep; `empmem` 0.76 is the weakest, small eval sets |
| Node 1 | `tjwarden`, `tjmemory` (candidate) | yes: regime verdict / root-cause tag with fixed `schema_keys` | text → JSON with `schema_keys` | same | held-out n=373 / n=102 (owner contract) | keep |
| Node 1 | **`dory`** (Nemotron Dory 1.0-4B, llama.cpp, kind `llama_server`) | **no**: general-purpose "reviewer / second-opinion worker" | free prompt → free text or JSON | on-demand, loopback, thinking off, idle stop | first real Hub review fabricated findings (law-001 SML audit §9.1); 8 of 9 debate sessions timed out | **quarantined**: moved to `quarantined_roles` in `config/serving.json` (branch `claude/quarantine-dory-trial-20261210`, 31fe583); also refused by the Hub routing gate. Artifacts preserved. Requires sml-serve restart on Node 1. |
| Node 3 local-AI gateway (`ai.traderjoe.local-ai`, running) | `functiongemma-270m` lane LOCAL_FUNCTION_DISPATCHER | yes: function/route dispatch | request → dispatch decision | sandbox-exec, 60 s request, memory watchdog, 300 s idle unload | not recorded in the preserved config | keep; record accuracy (follow-up) |
| Node 3 | `bge-small` LOCAL_EMBEDDING_RETRIEVER | yes: embeddings | text → 384-d vector | same | n/a (deterministic given weights) | keep |
| Node 3 | `gliner2` LOCAL_STRUCTURED_EXTRACTOR | yes: structured extraction with provenance | text → entities | same | not recorded | keep; record accuracy |
| Node 3 | `laya` LOCAL_LAYA | deterministic math, no model | queue item → numbers | same | n/a | keep (preferred form) |
| Node 3 | **`smollm2:360m`** lane LOCAL_MICRO_WORKER (`/v1/warden`) | **no**: "summaries, classification, tickets" (three tasks) | free text → text | same, plus `cloud_fallback` allowed for this lane | not recorded | **disable the lane** (staged, see `NODE3-local-ai-micro-worker.md`); only consumer found is `research/multi_agent_shadow/worker_registry.py`, which has no scheduled runner |
| Node 3 | `needle3` | reserved, not deployed | – | – | – | nothing to do |
| Node 3 `com.ollama.ollama` (10.13.13.4:11434) and `trader-joe-ollama-loopback` | Ollama daemons used as the dedicated **cloud** gateway for `glm-5.2:cloud` (device key) | n/a (cloud route) | – | WireGuard interface, no auth header required | – | keep; verify on Node 3 that `ollama list` holds only cloud aliases and embedding models, so no local chat model can be reached through this daemon (owner coordinator) |
| Node 3 `com.visionary.trader-joe-ollama-ab` (port 11440) | shadow A/B proxy glm-5.2 vs glm-5.3 cloud | n/a (cloud) | – | – | – | keep; not local |
| Node 3 `trader-joe-v4 research/multi_agent_shadow` | `TJ_SHADOW_LOCAL_MODEL` default `llama3.2:3b` tier "local" | **no** (general model tier) | – | experimental; department loops only read its stored summaries | – | dormant: no launchd/launcher runs it (grep of `deployment/`, `runtime/`). Do not start it. Follow-up: default the local tier to empty so it cannot be started by accident |
| Node 2 `com.visionary.empire.ollama` LaunchDaemon (127.0.0.1:11434, user `empire-model`) | `llama3.2:3b`, `qwen2.5:14b` (general) and `nomic-embed-text` | chat models **no**; embeddings yes | – | loopback only | – | chat paths closed by code: Hub `ollama-local` worker and `Local · node2` lane (b2c0cf6→ see Hub branch), control-plane `chat()` gate (d6c91d7). Daemon stays for embeddings (`empire.memory.tiers/experience`, `context_router`). Removing the two chat models frees ~11 GB on EmpireSecure but is a deletion: **owner authorization required** |
| Node 2 Hub `sml-node1@` worker | proxy to Node 1 roles, skill `sml_infer` only | yes | – | ssh identity, loopback on Node 1 | – | keep |
| Node 2 vendor `bin/llama-server` | binary only, no launchd label found | – | – | – | – | no action |

## Still unverified from this session
- Whether any local chat model is currently loaded on Node 2 or Node 3 Ollama (`ollama ps`), and the current `.env` values of the Hub (`OLLAMA_HOSTS`, `WORKFORCE_LOCAL_GENERAL_LLM`, `CHAPPIE_PROVIDER`).
- Accuracy figures for the Node 3 gateway components (not in the preserved config).
- Whether the Node 3 gateway really listens on 18791 (its `config.json`) while `docs/INVENTORY.md` gives 18791 to the memory service and 8742 to the gateway: one of the two documents is stale. `launchctl print` and `lsof -i :18791 -i :8742` on Node 3 settle it.
