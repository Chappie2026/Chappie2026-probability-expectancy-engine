# Runbook: remove the two unused local general-purpose chat models from Node 2 (owner decision 6, 2026-12-10)

**Preconditions, all four must be true before step 4. Stop and report if any is false.**

1. **Identities confirmed.** On Node 2 as the Ollama service user (`empire-model`, LaunchDaemon `com.visionary.empire.ollama`, models on EmpireSecure):
   ```bash
   OLLAMA_HOST=127.0.0.1:11434 ollama list            # expect exactly: llama3.2:3b, qwen2.5:14b, nomic-embed-text (any extra model: report, do not delete)
   OLLAMA_HOST=127.0.0.1:11434 ollama show llama3.2:3b --modelfile | head -3; OLLAMA_HOST=127.0.0.1:11434 ollama show qwen2.5:14b --modelfile | head -3
   ```
   Record the digests printed by `ollama list` in `EVIDENCE-node2-models-before.txt` (they are the recovery identifiers).
2. **Dependencies gone.** The Hub branch `claude/no-local-general-llm-20261210` and the control-plane branch `claude/local-llm-chat-gate-20261210` are deployed and running (no code path can request a chat model), and `ollama ps` shows no chat model loaded during a Hub job. Embeddings callers (`empire.memory.tiers/experience`, `context_router`) need only `nomic-embed-text`, which stays.
3. **Cloud replacement works.** `empire.worker_sessions` shows subscription workers only for the last 24 h, and the control plane's `empire info` reports `reasoning.key_configured: true` with at least one successful cloud `inference.cloud_chat` log line (or a documented decision that the brain is idle).
4. **Recoverable.** Both models are public library models: `ollama pull llama3.2:3b` / `ollama pull qwen2.5:14b` restore them (same digests if the library tags are unchanged; the recorded digests are the proof). No fine-tuned local model is involved.

**Removal (deletion; owner-approved in decision 6):**
```bash
OLLAMA_HOST=127.0.0.1:11434 ollama rm llama3.2:3b
OLLAMA_HOST=127.0.0.1:11434 ollama rm qwen2.5:14b
OLLAMA_HOST=127.0.0.1:11434 ollama list > EVIDENCE-node2-models-after.txt    # expect nomic-embed-text only
df -h /Volumes/EmpireSecure >> EVIDENCE-node2-models-after.txt                  # ~11 GB freed
```
Do **not** remove `nomic-embed-text`, anything under the Node 1 training room, the Node 3 gateway models, Trader Joe data, or any backup. Rollback: the two `ollama pull` commands above.
