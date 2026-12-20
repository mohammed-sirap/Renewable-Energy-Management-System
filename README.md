# Renewable Energy Management System

CMPE343 Database Management Systems and Programming I - Term Project (Fall 2026-2027), Cyprus International University.

A PostgreSQL database for a renewable energy company: power plants, equipment, monthly production, maintenance, employees, customers and energy sales. 9 tables, 19 management queries.

## Files

| File | Content |
|---|---|
| `01_schema.sql` | DDL: 9 tables, primary/foreign keys, CHECK/UNIQUE/DEFAULT constraints, 1 index, 1 view |
| `02_data.sql` | DML: INSERT statements with sample (fictional) data |
| `03_dml_operations.sql` | DML: INSERT, UPDATE and DELETE operations |
| `04_queries.sql` | 19 SQL queries (joins, subqueries, set operators, group functions, character/date/numeric functions, CASE, window function) |

## Run it (Supabase, Railway or Render)

1. Create a PostgreSQL project on the platform and invite the group members as collaborators.
2. Open the SQL editor and run the files in order: `01_schema.sql`, `02_data.sql`, `03_dml_operations.sql`, then `04_queries.sql` (one query at a time for screenshots).

## ER diagram

```mermaid
erDiagram
    region ||--o{ power_plant : "located in"
    region ||--o{ customer : "lives in"
    energy_source ||--o{ power_plant : "powers"
    power_plant ||--o{ equipment : "contains"
    power_plant ||--o{ production_record : "produces"
    power_plant ||--o{ employee : "employs"
    power_plant ||--o{ energy_sale : "supplies"
    employee ||--o{ employee : "manages"
    equipment ||--o{ maintenance_log : "serviced in"
    employee ||--o{ maintenance_log : "performs"
    customer ||--o{ energy_sale : "buys"
```
