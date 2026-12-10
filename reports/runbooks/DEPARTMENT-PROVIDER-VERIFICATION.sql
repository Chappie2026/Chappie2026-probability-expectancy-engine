-- Evidence queries for "every Empire department uses its intended intelligence provider" (run after deployment).
-- Node 2, database empire (port 15432): Hub workforce sessions, last 24 h. Expect provider in (anthropic, openai, google, empire) and
-- no row with provider = 'local' except client sml-node1 (single-purpose specialist). Any 'ollama' or 'dory-node1' row is a finding.
SELECT provider, model, auth_route, cost_category, count(*) AS sessions, max(ended_at) AS last_seen
  FROM empire.worker_sessions WHERE started_at > now() - interval '24 hours'
 GROUP BY 1,2,3,4 ORDER BY sessions DESC;
SELECT worker_id, client, enabled, availability, availability_reason FROM empire.workers ORDER BY client;   -- ollama/dory rows must be enabled=false, availability=retired

-- Node 3, database trader_joe (port 15433): department route audit. Expect resolved_model = 'glm-5.2:cloud', provider_profile tj_ollama,
-- auth_route ollama_device_key, route_verified true, for every department (TRD, FIN, NWS, MTB, discovery). Any other model is a finding.
SELECT department, resolved_model, provider_profile, auth_route, route_verified, count(*) AS calls, max(created_at) AS last_call
  FROM tj_org.ollama_route_audit WHERE created_at > now() - interval '24 hours'
 GROUP BY 1,2,3,4,5 ORDER BY department;

-- Node 2 shell (control plane): grep the brain log for cloud inference and for any refused local attempt.
--   grep -E "inference.cloud_chat|inference.local_chat_refused|CloudInferenceUnavailable" /Users/Shared/Empire/logs/*.log | tail -50
-- Node 2 / Node 3 shell: no chat model may be resident:  OLLAMA_HOST=127.0.0.1:11434 ollama ps   (expect empty or an embedding model only)
