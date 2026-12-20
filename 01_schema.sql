-- =====================================================================
-- Renewable Energy Management System  |  CMPE343 Term Project
-- 01_schema.sql : DDL (tables, keys, constraints, defaults, index, view)
-- Target DBMS   : PostgreSQL (Supabase / Railway / Render)
-- =====================================================================

DROP VIEW  IF EXISTS v_plant_summary;
DROP TABLE IF EXISTS energy_sale;
DROP TABLE IF EXISTS maintenance_log;
DROP TABLE IF EXISTS production_record;
DROP TABLE IF EXISTS equipment;
DROP TABLE IF EXISTS employee;
DROP TABLE IF EXISTS customer;
DROP TABLE IF EXISTS power_plant;
DROP TABLE IF EXISTS energy_source;
DROP TABLE IF EXISTS region;

-- 1. REGION ------------------------------------------------------------
CREATE TABLE region (
    region_id    INTEGER       PRIMARY KEY,
    region_name  VARCHAR(40)   NOT NULL UNIQUE,
    country      VARCHAR(40)   NOT NULL DEFAULT 'Cyprus',
    population   INTEGER       CHECK (population > 0)
);

-- 2. ENERGY_SOURCE -----------------------------------------------------
CREATE TABLE energy_source (
    source_id      INTEGER       PRIMARY KEY,
    source_name    VARCHAR(30)   NOT NULL UNIQUE,
    description    VARCHAR(120),
    avg_efficiency NUMERIC(5,2)  CHECK (avg_efficiency BETWEEN 0 AND 100)
);

-- 3. POWER_PLANT -------------------------------------------------------
CREATE TABLE power_plant (
    plant_id        INTEGER        PRIMARY KEY,
    plant_name      VARCHAR(60)    NOT NULL UNIQUE,
    source_id       INTEGER        NOT NULL,
    region_id       INTEGER        NOT NULL,
    capacity_mw     NUMERIC(8,2)   NOT NULL CHECK (capacity_mw > 0),
    commission_date DATE           NOT NULL,
    status          VARCHAR(15)    NOT NULL DEFAULT 'Active'
                    CHECK (status IN ('Active','Maintenance','Decommissioned')),
    CONSTRAINT fk_plant_source FOREIGN KEY (source_id) REFERENCES energy_source(source_id),
    CONSTRAINT fk_plant_region FOREIGN KEY (region_id) REFERENCES region(region_id)
);

-- 4. EMPLOYEE (self-referencing manager_id) ----------------------------
CREATE TABLE employee (
    employee_id  INTEGER        PRIMARY KEY,
    first_name   VARCHAR(30)    NOT NULL,
    last_name    VARCHAR(30)    NOT NULL,
    email        VARCHAR(80)    NOT NULL UNIQUE,
    job_title    VARCHAR(40)    NOT NULL,
    salary       NUMERIC(10,2)  NOT NULL CHECK (salary > 0),
    hire_date    DATE           NOT NULL,
    plant_id     INTEGER,
    manager_id   INTEGER,
    CONSTRAINT fk_emp_plant   FOREIGN KEY (plant_id)   REFERENCES power_plant(plant_id)  ON DELETE SET NULL,
    CONSTRAINT fk_emp_manager FOREIGN KEY (manager_id) REFERENCES employee(employee_id)  ON DELETE SET NULL
);

-- 5. EQUIPMENT ---------------------------------------------------------
CREATE TABLE equipment (
    equipment_id    INTEGER      PRIMARY KEY,
    plant_id        INTEGER      NOT NULL,
    equipment_name  VARCHAR(60)  NOT NULL,
    equipment_type  VARCHAR(30)  NOT NULL,
    manufacturer    VARCHAR(30),
    install_date    DATE         NOT NULL,
    status          VARCHAR(15)  NOT NULL DEFAULT 'Operational'
                    CHECK (status IN ('Operational','Faulty','Retired')),
    CONSTRAINT fk_equip_plant FOREIGN KEY (plant_id) REFERENCES power_plant(plant_id) ON DELETE CASCADE
);

-- 6. PRODUCTION_RECORD (monthly energy output per plant) ---------------
CREATE TABLE production_record (
    record_id      INTEGER       PRIMARY KEY,
    plant_id       INTEGER       NOT NULL,
    record_date    DATE          NOT NULL,
    energy_mwh     NUMERIC(10,2) NOT NULL CHECK (energy_mwh >= 0),
    downtime_hours NUMERIC(6,1)  NOT NULL DEFAULT 0 CHECK (downtime_hours >= 0),
    CONSTRAINT fk_prod_plant FOREIGN KEY (plant_id) REFERENCES power_plant(plant_id) ON DELETE CASCADE,
    CONSTRAINT uq_prod_plant_date UNIQUE (plant_id, record_date)
);

-- 7. MAINTENANCE_LOG ---------------------------------------------------
CREATE TABLE maintenance_log (
    maintenance_id   INTEGER       PRIMARY KEY,
    equipment_id     INTEGER       NOT NULL,
    employee_id      INTEGER,
    maintenance_date DATE          NOT NULL,
    maintenance_type VARCHAR(15)   NOT NULL
                     CHECK (maintenance_type IN ('Preventive','Corrective','Inspection')),
    cost             NUMERIC(10,2) NOT NULL DEFAULT 0 CHECK (cost >= 0),
    notes            VARCHAR(200),
    CONSTRAINT fk_maint_equip FOREIGN KEY (equipment_id) REFERENCES equipment(equipment_id) ON DELETE CASCADE,
    CONSTRAINT fk_maint_emp   FOREIGN KEY (employee_id)  REFERENCES employee(employee_id)   ON DELETE SET NULL
);

-- 8. CUSTOMER ----------------------------------------------------------
CREATE TABLE customer (
    customer_id    INTEGER       PRIMARY KEY,
    customer_name  VARCHAR(60)   NOT NULL,
    customer_type  VARCHAR(15)   NOT NULL
                   CHECK (customer_type IN ('Residential','Commercial','Industrial','Government')),
    region_id      INTEGER       NOT NULL,
    email          VARCHAR(80)   UNIQUE,
    join_date      DATE          NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT fk_cust_region FOREIGN KEY (region_id) REFERENCES region(region_id)
);

-- 9. ENERGY_SALE -------------------------------------------------------
CREATE TABLE energy_sale (
    sale_id        INTEGER       PRIMARY KEY,
    customer_id    INTEGER       NOT NULL,
    plant_id       INTEGER       NOT NULL,
    sale_date      DATE          NOT NULL,
    energy_mwh     NUMERIC(10,2) NOT NULL CHECK (energy_mwh > 0),
    price_per_mwh  NUMERIC(8,2)  NOT NULL CHECK (price_per_mwh > 0),
    payment_status VARCHAR(10)   NOT NULL DEFAULT 'Pending'
                   CHECK (payment_status IN ('Paid','Pending','Overdue')),
    CONSTRAINT fk_sale_customer FOREIGN KEY (customer_id) REFERENCES customer(customer_id),
    CONSTRAINT fk_sale_plant    FOREIGN KEY (plant_id)    REFERENCES power_plant(plant_id)
);

-- Index to speed up date-range reporting on production data
CREATE INDEX idx_production_date ON production_record (record_date);

-- View: one-row-per-plant summary used by management dashboards
CREATE VIEW v_plant_summary AS
SELECT p.plant_id, p.plant_name, s.source_name, r.region_name,
       p.capacity_mw, p.status
FROM   power_plant p
JOIN   energy_source s ON p.source_id = s.source_id
JOIN   region r        ON p.region_id = r.region_id;
