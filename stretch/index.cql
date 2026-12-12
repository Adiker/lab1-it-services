-- ai-generated: 100% - Codex copied the actor table's shape and added a global index for D-23.
CREATE KEYSPACE IF NOT EXISTS gh_vnodes
  WITH replication = {'class': 'NetworkTopologyStrategy', 'replication_factor': 3}
  AND tablets = {'enabled': false};

-- buckets: 29
CREATE TABLE IF NOT EXISTS gh_vnodes.events_by_actor (
  actor text,
  day date,
  bucket int,
  created_at timestamp,
  event_id bigint,
  type text,
  repo text,
  PRIMARY KEY ((actor, day, bucket), created_at, event_id)
);

CREATE INDEX IF NOT EXISTS actor_lookup ON gh_vnodes.events_by_actor (actor);
