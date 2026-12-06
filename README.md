# dbs-analytics

A small data warehouse in PostgreSQL, built for the take-home assignment in Database Systems, fall 2026. The topic is Data Analytics, chapter 11 of Silberschatz et al., *Database System Concepts*.

A normalised webshop database is cleaned and loaded into a star schema by an ETL script, and the warehouse is analysed with OLAP queries in SQL.

## Run

Requires Docker.

```bash
docker compose up -d
```

The first start builds the whole database and takes about a minute. Check the build with

```bash
docker compose exec db psql -U dbs -d shop -f /checks/verify.sql
```

All five checks should print `t`. Run a query the same way, for example

```bash
docker compose exec db psql -U dbs -d shop -f /queries/q03_slice.sql
```

To start over, run `docker compose down -v` and then `docker compose up -d` again.

Connect with any PostgreSQL client on `localhost:5432`, database `shop`, user `dbs`, password `dbs`.

## Contents

| Folder | Contents |
| --- | --- |
| `db/init` | Build scripts, run in order on the first start. Source schema, data generation, star schema, ETL and a materialized view |
| `queries` | Eleven analysis queries, one file each |
| `checks` | Verification script |
| `results` | Saved output of every query and check |
| `docs` | ER diagrams of the source and the warehouse |

## Queries

| File | Concept |
| --- | --- |
| `q01_crosstab.sql` | Cross-tab |
| `q02_crosstab_totals.sql` | Cross-tab with totals, `ROLLUP` and `GROUPING()` |
| `q03_slice.sql` | Slice |
| `q04_dice.sql` | Dice |
| `q05_drill_down.sql` | Drill-down |
| `q06_roll_up.sql` | Roll-up |
| `q07_cube.sql` | `CUBE` |
| `q08_rollup.sql` | `ROLLUP` compared with `CUBE` |
| `q09_grouping_sets.sql` | `GROUPING SETS` |
| `q10_materialized_view.sql` | Precomputation with a materialized view |
| `q11_association_rules.sql` | Association rules |

## Data

The data is generated with a fixed random seed, so every build gives the same result. It covers 2024 and 2025, with about 300 000 orders and 1 million order lines in the source and about 925 000 sales in the warehouse.

Errors are added to the source on purpose for the ETL to clean, such as duplicate customers, misspelt city names and invalid quantities. Patterns are added for the analysis to find, such as seasonal sales, popular products, a link between sales channel and category, and products often bought together.