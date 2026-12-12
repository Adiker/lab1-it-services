-- ai-generated: 100% - Codex wrote the CQL from the published query and loader contracts.
CREATE KEYSPACE IF NOT EXISTS gh
  WITH replication = {'class': 'NetworkTopologyStrategy', 'replication_factor': 3};

CREATE TABLE IF NOT EXISTS gh.events_by_repo (
  repo text,
  day date,
  bucket int,
  created_at timestamp,
  event_id bigint,
  type text,
  actor text,
  PRIMARY KEY ((repo, day, bucket), created_at, event_id)
);

CREATE TABLE IF NOT EXISTS gh.events_by_actor (
  actor text,
  day date,
  bucket int,
  created_at timestamp,
  event_id bigint,
  type text,
  repo text,
  PRIMARY KEY ((actor, day, bucket), created_at, event_id)
);

CREATE TABLE IF NOT EXISTS gh.events_by_ticket (
  ticket_id uuid,
  at timestamp,
  phase text,
  priority text,
  state text,
  PRIMARY KEY (ticket_id, at, phase)
);
