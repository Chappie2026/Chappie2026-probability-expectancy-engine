#!/usr/bin/env bash
# Read-only audit of memory pressure and GUI processes on Node 2 (owner GO 2026-12-10: investigate unnecessary GUI
# processes and excessive memory pressure). Prints evidence; changes nothing. Run as chappiemac2 on Node 2.
set -u
echo "== $(date -u +%FT%TZ) $(hostname)"; uptime
echo "== swap / pressure"; sysctl vm.swapusage; memory_pressure | tail -1
echo "== top 20 by resident footprint"; top -l 1 -o mem -n 20 -stats pid,command,mem,cpu | tail -21
echo "== GUI applications running (owner decides which stay)"; osascript -e 'tell application "System Events" to get name of every application process whose background only is false' 2>/dev/null
echo "== login items (candidates to disable so they do not return after reboot)"; osascript -e 'tell application "System Events" to get the name of every login item' 2>/dev/null
echo "== Empire services, resident memory (these stay)"; ps -axo rss,pid,comm | grep -Ei "node|python|ollama|postgres|nats|qdrant|nginx" | grep -v grep | sort -rn | head -15
echo "== ollama loaded models (expect none during idle)"; OLLAMA_HOST=127.0.0.1:11434 ollama ps 2>/dev/null
echo
echo "Recommendation input: GUI apps that are not part of the Empire (password manager helpers, ChatGPT/Codex desktop renderers, Mail) consumed 3.1 GB + 0.9 GB + renderers in the 2026-12-06 baseline while swap was 8.1/9.2 GB. The owner decides which to quit and remove from login items; none is quit by this script."
