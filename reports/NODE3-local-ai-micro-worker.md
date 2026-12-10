# Staged: disable the smollm2 micro-worker lane on the Node 3 local-AI gateway

**Status: STAGED, not applied.** `~/workspace/trader-joe-local-ai` on Node 3 is not a git repository (preserved only as a snapshot), so the change is written here for the owner coordinator.

Why: the lane `LOCAL_MICRO_WORKER` (component `smollm2:360m`, endpoint `/v1/warden`) is described in the gateway's own config as "summaries, classification, tickets", three tasks, with a cloud fallback allowed for it. That violates the single-task rule. The only consumer found in the repositories is `trader-joe-v4/research/multi_agent_shadow/worker_registry.py` (shadow advisory, no scheduled runner).

Change to `node3_local_ai/config.json` (keep the `smollm2` component block so the artifact and its path stay documented):

```diff
   "lanes": {
     "LOCAL_FUNCTION_DISPATCHER": {"component": "functiongemma", "endpoint": "/v1/dispatch"},
-    "LOCAL_MICRO_WORKER": {"component": "smollm2", "endpoint": "/v1/warden"},
     "LOCAL_EMBEDDING_RETRIEVER": {"component": "bge-small", "endpoint": "/v1/embed"},
     ...
   },
-  "cloud_fallback": {"lane": "OLLAMA_CLOUD_TRADER_JOE", "allowed_for": ["LOCAL_MICRO_WORKER"], ...}
+  "cloud_fallback": {"lane": "OLLAMA_CLOUD_TRADER_JOE", "allowed_for": [], ...}
```

Procedure (Node 3, user chappie3; `launchctl` is an owner-coordinator action):
1. `cp node3_local_ai/config.json node3_local_ai/config.json.bak-$(date -u +%Y%m%dT%H%M%SZ)`
2. Apply the diff above; `python3 -m json.tool node3_local_ai/config.json > /dev/null`.
3. Read `node3_local_ai/gateway.py` for how a request to an unconfigured lane is answered (expected: 404/`LANE_NOT_CONFIGURED`); if it would crash at start-up instead, keep the lane but point `allowed_for` to `[]` and report back.
4. `launchctl kickstart -k gui/$(id -u)/ai.traderjoe.local-ai`; then `curl -s http://127.0.0.1:<port>/health` and `curl -s -X POST http://127.0.0.1:<port>/v1/warden -d '{}'` must show the lane absent.
5. Record the two curl outputs as evidence; rollback is the `.bak` copy plus the same kickstart.
