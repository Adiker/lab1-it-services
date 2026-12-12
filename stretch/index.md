<!-- ai-generated: 100% - Codex documented the measured index metadata and guardrails. -->

# A secondary index is a materialized view

The index is on `actor` in a vnode keyspace. The base table has the same columns and primary key as `gh.events_by_actor`. With tablets disabled, it can create the global index on this single-rack ring at RF 3.

```console
$ docker compose -f ring/compose.yml exec -T n1 cqlsh -e 'SELECT keyspace_name, view_name, base_table_name FROM system_schema.views;'

 keyspace_name | view_name | base_table_name
---------------+-----------+-----------------


(0 rows)
$ docker compose -f ring/compose.yml exec -T n1 cqlsh < stretch/index.cql
$ docker compose -f ring/compose.yml exec -T n1 cqlsh -e 'SELECT keyspace_name, view_name, base_table_name FROM system_schema.views;'

 keyspace_name | view_name          | base_table_name
---------------+--------------------+-----------------
     gh_vnodes | actor_lookup_index | events_by_actor

(1 rows)
$ docker compose -f ring/compose.yml exec -T n1 cqlsh -e 'SELECT column_name, kind, position, type FROM system_schema.columns WHERE keyspace_name = '"'"'gh_vnodes'"'"' AND table_name = '"'"'actor_lookup_index'"'"';'

 column_name | kind          | position | type
-------------+---------------+----------+-----------
       actor | partition_key |        0 |      text
      bucket |    clustering |        2 |       int
  created_at |    clustering |        3 | timestamp
         day |    clustering |        1 |      date
    event_id |    clustering |        4 |    bigint
   idx_token |    clustering |        0 |    bigint

(6 rows)
```

ScyllaDB created `actor_lookup_index` over `events_by_actor`. Its partition key is `actor` alone. After the generated `idx_token`, its clustering columns keep the base-table day, bucket, timestamp and event ID, so an index lookup can locate each base row. Those columns no longer spread one actor's rows across multiple partitions in the view. After the same slice was loaded and flushed, each node flagged at least one SSTable fragment of the bot's view partition. On n1 the three flagged fragments had 6,405, 2,782 and 1,605 rows, which sum to 10,792. The thresholds apply to individual SSTables, so there can be multiple records for one logical partition and fragments below the thresholds are absent from this diagnostic. The bucketed base table produced zero records.

```console
$ ./itsmlab.sh guardrails 7 --keyspace gh_vnodes
guardrails 7: 3 nodes flushed (gh_vnodes) and read in 2 s; views read with their tables: gh_vnodes.actor_lookup_index
n1 (172.30.70.11): 3 record(s)
  gh_vnodes.actor_lookup_index     large_partitions  partition 'github-actions[bot]' 6405 rows 273749 bytes
  gh_vnodes.actor_lookup_index     large_partitions  partition 'github-actions[bot]' 2782 rows 116836 bytes
  gh_vnodes.actor_lookup_index     large_partitions  partition 'github-actions[bot]' 1605 rows 67423 bytes
n2 (172.30.70.12): 2 record(s)
  gh_vnodes.actor_lookup_index     large_partitions  partition 'github-actions[bot]' 7186 rows 307332 bytes
  gh_vnodes.actor_lookup_index     large_partitions  partition 'github-actions[bot]' 2954 rows 124062 bytes
n3 (172.30.70.13): 2 record(s)
  gh_vnodes.actor_lookup_index     large_partitions  partition 'github-actions[bot]' 7186 rows 307332 bytes
  gh_vnodes.actor_lookup_index     large_partitions  partition 'github-actions[bot]' 2945 rows 123684 bytes
convicted:     gh_vnodes.actor_lookup_index (a view of events_by_actor)
not convicted: gh_vnodes.events_by_actor
```
