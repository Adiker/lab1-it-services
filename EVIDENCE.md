---
lab7_ai_draft:
  source: instructor
  verdict: refuted
  slice: practice
  slice_sha256: fd55ad9aaebfb382484d237f4bd49165ab0fcc35b466052f3db4cd7bb586c901
  scylla_yaml_sha256: 5806b13274cf2500f400e389d3280996e4797d7a83131a08925d5a6522f92766
  reason: "ScyllaDB recorded 10792 rows for github-actions[bot] in instructor.events_by_actor on n1, n2 and n3."
lab7_stress:
  image: scylladb/cassandra-stress:3.21.1
  command: "write n=60000 cl=QUORUM -schema replication(strategy=NetworkTopologyStrategy,replication_factor=3) -rate threads=32 fixed=2000/s -node 172.30.70.11 -mode native cql3"
  op_rate: 1967
  p99_ms: 0.3
  p999_ms: 1.0
  max_ms: 5.2
---
<!-- ai-generated: 100% - Codex wrote the analysis and assembled it from the local ScyllaDB, checker and stress transcripts. -->

# Lab 7 evidence

## AI draft

I used the instructor control permitted by D-15 as the recorded draft. The same bytes are in `db/instructor-hot-partition.cql` and `db/ai-model-proposal.cql`. Its `instructor` keyspace uses NetworkTopologyStrategy with RF 3. The partition keys are `repo` and `actor` respectively, and each table clusters by `created_at DESC` then `event_id ASC`. The loader wrote 66,249 rows to each table. After all replicas were flushed, the database recorded the bot's 10,792 rows in a single actor partition at all three nodes. That was enough to refute the draft. The partition occupied 713,568 bytes, below the size threshold, so the row-count threshold is the one the evidence isolates.

At D-05's upper bounds, the same keys allow one actor partition to reach 12,000 rows and one repository partition to reach 1,500 rows. The practice run exposed the first risk, while its busiest repository had only 521 rows. The final model retains query-specific tables and the timestamp/ID clustering pair. It adds a UTC day and ID-based bucket to spread writes for each actor or repository.

```text
$ ./itsmlab.sh guardrails 7 --keyspace instructor
guardrails 7: 3 nodes flushed (instructor) and read in 2 s
n1 (172.30.70.11): 1 record(s)
  instructor.events_by_actor        large_partitions  partition 'github-actions[bot]' 10792 rows 713568 bytes
n2 (172.30.70.12): 1 record(s)
  instructor.events_by_actor        large_partitions  partition 'github-actions[bot]' 10792 rows 713568 bytes
n3 (172.30.70.13): 1 record(s)
  instructor.events_by_actor        large_partitions  partition 'github-actions[bot]' 10792 rows 713568 bytes
convicted:     instructor.events_by_actor
not convicted: instructor.events_by_repo
```

## Guardrails

```text
$ docker compose -f ring/compose.yml exec -T n1 cqlsh -e 'SELECT keyspace_name, table_name, partition_key, rows, partition_size FROM system.large_partitions WHERE keyspace_name = '"'"'instructor'"'"' AND table_name = '"'"'events_by_actor'"'"';'

 keyspace_name | table_name | partition_key | rows | partition_size
---------------+------------+---------------+------+----------------


(0 rows)
$ docker compose -f ring/compose.yml exec -T n1 nodetool flush instructor
$ docker compose -f ring/compose.yml exec -T n2 nodetool flush instructor
$ docker compose -f ring/compose.yml exec -T n3 nodetool flush instructor
$ docker compose -f ring/compose.yml exec -T n1 cqlsh -e 'SELECT keyspace_name, table_name, partition_key, rows, partition_size FROM system.large_partitions WHERE keyspace_name = '"'"'instructor'"'"' AND table_name = '"'"'events_by_actor'"'"';'

 keyspace_name | table_name      | partition_key       | rows  | partition_size
---------------+-----------------+---------------------+-------+----------------
    instructor | events_by_actor | github-actions[bot] | 10792 |         713568

(1 rows)
```

The first query returned zero records. The writes were still in memtables, and `system.large_partitions` reports partitions detected in individual SSTables. Flushing wrote the rows to disk and exposed the partition on each node. With RF 3 across three nodes, all three hold a replica, so each reported 10,792 rows for the same key. This is the count of stored clustering rows per replica, with one distinct timestamp/ID pair per event. The comparison uses the course configuration and a fresh load, where the flushed SSTable contains the full partition.

## Model

The three prepared queries are:

```sql
SELECT event_id FROM gh.events_by_repo
WHERE repo = :repo AND day = :day AND bucket IN :buckets
  AND created_at >= :from_ts AND created_at < :to_ts;

SELECT event_id FROM gh.events_by_actor
WHERE actor = :actor AND day = :day AND bucket IN :buckets
  AND created_at >= :from_ts AND created_at < :to_ts;

SELECT at, phase FROM gh.events_by_ticket WHERE ticket_id = :ticket_id;
```

The archive queries give ScyllaDB complete partition keys: repository or actor, the UTC date, and every allowed bucket. Inside each partition the first clustering column, `created_at`, supports the half-open range. The second, `event_id`, keeps events that share the same second in distinct rows. The caller treats the results as a set of event IDs. A globally ordered feed across buckets would require a merge in the caller.

| Table | Partition key | Clustering columns | Buckets | D-05 sizing per partition | Headroom at mean + 5σ |
| --- | --- | --- | ---: | --- | ---: |
| `events_by_repo` | `(repo, day, bucket)` | `created_at, event_id` | 5 | 1,500 / 5 = 300 rows on average, σ ≈ 15.5 | about 623 rows |
| `events_by_actor` | `(actor, day, bucket)` | `created_at, event_id` | 29 | 12,000 / 29 ≈ 414 rows on average, σ ≈ 20.0 | about 486 rows |
| `events_by_ticket` | `ticket_id` | `at, phase` | 1 | At most four rows per ticket | at least 996 rows |

The loader assigns a bucket using `event_id mod B`. If residues behave like independent uniform draws, a bucket's mean is `n/B` and its standard deviation is `sqrt(n × (1/B) × (1 − 1/B))`. The table uses mean + 5σ as a sizing reference, about 378 and 514 rows respectively. A heavily skewed set of residues could exceed that estimate because D-05 bounds the number of events per key and alone imposes no limit on how many IDs share a residue. On the practice slice, the busiest repository's five buckets contained 94–112 rows and the busiest actor's 29 buckets contained 334–411. The actual largest partition had 112 repo rows and 411 actor rows across their respective tables. Those observations check how modulo spread behaved on this input.

The date boundary starts a fresh set of partitions each UTC day. Every event in a 15-minute slice has the same date, so only the residue spreads that slice across partitions. A day's total can also exceed one slice's count if the data is retained for multiple windows. Each lookup enumerates five repository partitions or 29 actor partitions even for a two-second window. The unequal bucket counts reserve more headroom for the higher-volume actor keys without imposing equivalent fan-out on repository reads. Event IDs are fixed-width, the other values are short scalar fields, and the schema stores neither archive payloads nor collections.

For tickets, the Lab 2 stream emits at most one event per recorded phase. With only four phases, a single partition per ticket is sufficient. The practice ticket's `created` and `acknowledged` phases shared the same timestamp and occupied separate rows because the clustering key includes both `at` and `phase`. The two later timestamps completed its four-row history.

After loading the archive rows and the ticket events, the same tool flushed the final model and checked all three large-data tables on each replica.

```text
$ ./itsmlab.sh guardrails 7 --keyspace gh
guardrails 7: 3 nodes flushed (gh) and read in 3 s
n1 (172.30.70.11): 0 record(s)
n2 (172.30.70.12): 0 record(s)
n3 (172.30.70.13): 0 record(s)
convicted:     none
not convicted: gh.events_by_actor, gh.events_by_repo, gh.events_by_ticket
```

## CAP

```console
$ docker compose -f ring/compose.yml stop n2 n3
 Container itsm-lab7-n3-1 Stopping
 Container itsm-lab7-n2-1 Stopping
 Container itsm-lab7-n3-1 Stopped
 Container itsm-lab7-n2-1 Stopped
$ docker compose -f ring/compose.yml exec -T n1 nodetool status
Datacenter: datacenter1
=======================
Status=Up/Down/eXcluded
|/ State=Normal/Leaving/Joining/Moving
-- Address      Load     Tokens Owns Host ID                              Rack
UN 172.30.70.11 6.85 MiB 256    ?    0b5902c3-70ae-4f8f-856b-0234071dc593 rack1
DN 172.30.70.12 6.81 MiB 256    ?    af1d6804-cd6c-4d21-91c8-d5af913405e5 rack1
DN 172.30.70.13 6.81 MiB 256    ?    d29a6715-d9fe-406b-9b52-f351d8de2e8b rack1

Note: Non-system keyspaces don't have the same replication settings, effective ownership information is meaningless
$ docker compose -f ring/compose.yml exec -T n1 cqlsh -e 'CONSISTENCY ONE; SELECT event_id FROM gh.events_by_actor WHERE actor = '"'"'github-actions[bot]'"'"' AND day = '"'"'2025-01-15'"'"' AND bucket IN (0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28) AND created_at >= '"'"'2025-01-15 15:00:00+0000'"'"' AND created_at < '"'"'2025-01-15 15:00:02+0000'"'"';'
Consistency level set to ONE.

 event_id
-------------
 45588039065
 45588038776
 45588038284
 45588038808
 45588039128
 45588039013
 45588038670
 45588038902
 45588038325
 45588038818
 45588038153
 45588038096
 45588038097
 45588038155
 45588038824
 45588039114
 45588038448
 45588038682
 45588038220
 45588038539
 45588038655

(21 rows)
$ docker compose -f ring/compose.yml exec -T n1 cqlsh -e 'CONSISTENCY QUORUM; SELECT event_id FROM gh.events_by_actor WHERE actor = '"'"'github-actions[bot]'"'"' AND day = '"'"'2025-01-15'"'"' AND bucket IN (0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28) AND created_at >= '"'"'2025-01-15 15:00:00+0000'"'"' AND created_at < '"'"'2025-01-15 15:00:02+0000'"'"';'
<stdin>:1:NoHostAvailable: ('Unable to complete the operation against any hosts', {<Host: 172.30.70.11:9042 datacenter1>: Unavailable('Error from server: code=1000 [Unavailable exception] message="Cannot achieve consistency level for cl QUORUM. Requires 2, alive 1" info={\'consistency\': \'QUORUM\', \'required_replicas\': 2, \'alive_replicas\': 1}')})
Consistency level set to QUORUM.
$ docker compose -f ring/compose.yml exec -T n1 cqlsh --request-timeout=90 -e 'CREATE TABLE gh.cap_probe (pk int PRIMARY KEY);'
<stdin>:1:NoHostAvailable: ('Unable to complete the operation against any hosts', {<Host: 172.30.70.11:9042 datacenter1>: <Error from server: code=0000 [Server error] message="group [0b91df61-f64d-11f1-812f-33d629bdaa86] raft operation [read_barrier] timed out, there is no raft quorum, total voters count 3, alive voters count 1, dead voters [af1d6804-cd6c-4d21-91c8-d5af913405e5,d29a6715-d9fe-406b-9b52-f351d8de2e8b]">})
DDL elapsed 61.975 s
$ docker compose -f ring/compose.yml start n2 n3
 Container itsm-lab7-n1-1 Waiting
 Container itsm-lab7-n1-1 Healthy
 Container itsm-lab7-n3-1 Starting
 Container itsm-lab7-n2-1 Starting
 Container itsm-lab7-n3-1 Started
 Container itsm-lab7-n2-1 Started
$ docker compose -f ring/compose.yml exec -T n1 nodetool status
Datacenter: datacenter1
=======================
Status=Up/Down/eXcluded
|/ State=Normal/Leaving/Joining/Moving
-- Address      Load      Tokens Owns Host ID                              Rack
UN 172.30.70.11 14.82 MiB 256    ?    0b5902c3-70ae-4f8f-856b-0234071dc593 rack1
UN 172.30.70.12 6.81 MiB  256    ?    af1d6804-cd6c-4d21-91c8-d5af913405e5 rack1
UN 172.30.70.13 6.81 MiB  256    ?    d29a6715-d9fe-406b-9b52-f351d8de2e8b rack1

Note: Non-system keyspaces don't have the same replication settings, effective ownership information is meaningless
```

With n2 and n3 down, n1 held a replica for each bucket queried. `ONE` needed one replica and returned 21 rows. `QUORUM` needed two of the three replicas and the coordinator already knew only one was alive, so it refused the request without waiting for the missing replica. The DDL went through Raft group 0, where a schema change needs two of the three voters. The server waited for a majority and returned its Raft quorum error after about 62.0 seconds as measured by the invoking shell. The client timeout gave the server enough time to return that error. This ring could serve a read on its existing schema at `ONE` while the control plane could neither agree on nor install a new schema. Starting the peers restored the three `UN` entries.

## Stress

```console
$ docker run --rm --network itsm-lab7_ring scylladb/cassandra-stress:3.21.1 write n=60000 cl=QUORUM -schema 'replication(strategy=NetworkTopologyStrategy,replication_factor=3)' -rate threads=32 fixed=2000/s -node 172.30.70.11 -mode native cql3
Results:
Op rate                   :    1,967 op/s  [WRITE: 1,967 op/s]
Partition rate            :    1,967 pk/s  [WRITE: 1,967 pk/s]
Row rate                  :    1,967 row/s [WRITE: 1,967 row/s]
Latency mean              :    0.2 ms [WRITE: 0.2 ms]
Latency median            :    0.2 ms [WRITE: 0.2 ms]
Latency 95th percentile   :    0.3 ms [WRITE: 0.3 ms]
Latency 99th percentile   :    0.3 ms [WRITE: 0.3 ms]
Latency 99.9th percentile :    1.0 ms [WRITE: 1.0 ms]
Latency max               :    5.2 ms [WRITE: 5.2 ms]
```

The fixed schedule targeted 2,000 writes/s for 30 seconds. The summary reported 1967 writes/s, p99 of 0.3 ms, p99.9 of 1.0 ms, and a single-run maximum of 5.2 ms. The p99 measures the point at or below which roughly 99% of writes finished. The maximum captures the slowest observed write, including time queued after its scheduled start. At `QUORUM` each write needs two replica acknowledgements under RF 3, so excess latency can come from client scheduling, queueing or waiting for the second replica. This summary does not attribute the longest write to one of these causes.

The `fixed=` schedule measures latency from the intended start of each operation. If the driver falls behind, operations planned during that delay still contribute their waiting time. A load generator that submits the next request only when a worker finishes its previous one generates fewer measurements during a stall, which can understate the tail through coordinated omission.
