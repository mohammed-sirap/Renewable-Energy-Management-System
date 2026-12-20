-- =====================================================================
-- Renewable Energy Management System | 04_queries.sql
-- 19 queries for management reporting (PostgreSQL syntax)
-- Each query starts with a "-- Qn | title | purpose" header line.
-- =====================================================================

-- Q1 | Active plants with source and region (INNER JOIN, ORDER BY) | Overview of the operating fleet
SELECT p.plant_name, s.source_name, r.region_name, p.capacity_mw, p.commission_date
FROM power_plant p
INNER JOIN energy_source s ON p.source_id = s.source_id
INNER JOIN region r        ON p.region_id = r.region_id
WHERE p.status = 'Active'
ORDER BY p.capacity_mw DESC;

-- Q2 | Installed capacity by energy source (JOIN ... USING, GROUP BY, SUM, AVG) | Which technologies dominate the portfolio
SELECT s.source_name,
       COUNT(*)                   AS plant_count,
       SUM(capacity_mw)           AS total_capacity_mw,
       ROUND(AVG(capacity_mw), 2) AS avg_capacity_mw
FROM power_plant p
JOIN energy_source s USING (source_id)
GROUP BY s.source_name
ORDER BY total_capacity_mw DESC;

-- Q3 | Customers and their regions (NATURAL JOIN) | Customer geography
SELECT customer_name, customer_type, region_name
FROM customer
NATURAL JOIN region
ORDER BY region_name, customer_name;

-- Q4 | Equipment that has never been maintained (LEFT OUTER JOIN, IS NULL) | Spot neglected assets
SELECT e.equipment_id, e.equipment_name, e.equipment_type, p.plant_name, e.status
FROM equipment e
JOIN power_plant p ON e.plant_id = p.plant_id
LEFT JOIN maintenance_log m ON e.equipment_id = m.equipment_id
WHERE m.maintenance_id IS NULL
ORDER BY p.plant_name, e.equipment_id;

-- Q5 | Employees and their managers (SELF JOIN, COALESCE) | Organisation structure
SELECT e.first_name || ' ' || e.last_name AS employee,
       e.job_title,
       COALESCE(m.first_name || ' ' || m.last_name, 'No manager (top level)') AS manager
FROM employee e
LEFT JOIN employee m ON e.manager_id = m.employee_id
ORDER BY manager, employee;

-- Q6 | Plants with more than 30,000 MWh produced in H1 2026 (GROUP BY, HAVING, BETWEEN) | Top-performing plants
SELECT p.plant_name,
       SUM(pr.energy_mwh)           AS total_mwh,
       ROUND(AVG(pr.energy_mwh), 1) AS avg_monthly_mwh,
       MAX(pr.energy_mwh)           AS best_month_mwh
FROM production_record pr
JOIN power_plant p ON pr.plant_id = p.plant_id
WHERE pr.record_date BETWEEN '2026-01-01' AND '2026-06-30'
GROUP BY p.plant_name
HAVING SUM(pr.energy_mwh) > 30000
ORDER BY total_mwh DESC;

-- Q7 | Monthly production of the whole fleet (date function TO_CHAR, GROUP BY) | Seasonal trend
SELECT TO_CHAR(record_date, 'YYYY-MM') AS month,
       COUNT(DISTINCT plant_id)        AS plants_reporting,
       ROUND(SUM(energy_mwh), 1)       AS total_mwh,
       ROUND(AVG(downtime_hours), 1)   AS avg_downtime_hours
FROM production_record
GROUP BY TO_CHAR(record_date, 'YYYY-MM')
ORDER BY month;

-- Q8 | Plants larger than the average capacity (single-row subquery) | Identify large plants
SELECT plant_name, capacity_mw
FROM power_plant
WHERE capacity_mw > (SELECT AVG(capacity_mw) FROM power_plant)
ORDER BY capacity_mw DESC;

-- Q9 | Customers that never bought energy (correlated subquery, NOT EXISTS) | Sales opportunities
SELECT c.customer_name, c.customer_type, c.join_date
FROM customer c
WHERE NOT EXISTS (SELECT 1 FROM energy_sale s WHERE s.customer_id = c.customer_id)
ORDER BY c.join_date;

-- Q10 | Revenue by customer type (JOIN, SUM, COUNT, AVG, ROUND) | Which segment earns the most
SELECT c.customer_type,
       COUNT(s.sale_id)                            AS num_sales,
       ROUND(SUM(s.energy_mwh), 1)                 AS total_mwh,
       ROUND(SUM(s.energy_mwh * s.price_per_mwh), 2) AS revenue_eur,
       ROUND(AVG(s.price_per_mwh), 2)              AS avg_price_eur
FROM customer c
JOIN energy_sale s ON c.customer_id = s.customer_id
GROUP BY c.customer_type
ORDER BY revenue_eur DESC;

-- Q11 | Technical staff directory (character functions UPPER, LOWER, SUBSTR, LENGTH, REPLACE, LIKE) | HR report
SELECT UPPER(last_name) || ', ' || first_name           AS full_name,
       LOWER(email)                                     AS email,
       SUBSTR(first_name, 1, 1) || SUBSTR(last_name, 1, 1) AS initials,
       LENGTH(email)                                    AS email_length,
       REPLACE(job_title, 'Maintenance', 'Maint.')      AS short_title
FROM employee
WHERE job_title LIKE '%Technician%' OR job_title LIKE '%Engineer%'
ORDER BY last_name;

-- Q12 | Length of service of the 8 longest-serving employees (date functions EXTRACT, date arithmetic, FLOOR) | Loyalty reporting at 20 Dec 2026
SELECT first_name || ' ' || last_name                      AS employee,
       hire_date,
       EXTRACT(YEAR FROM hire_date)                        AS hire_year,
       FLOOR((DATE '2026-12-20' - hire_date) / 365.25)     AS years_of_service
FROM employee
ORDER BY hire_date
LIMIT 8;

-- Q13 | CO2 avoided per energy source (numeric functions ROUND, CEIL, FLOOR; 0.65 t CO2/MWh assumed) | Environmental impact
SELECT s.source_name,
       ROUND(SUM(pr.energy_mwh), 0)           AS total_mwh,
       ROUND(SUM(pr.energy_mwh) * 0.65, 1)    AS co2_avoided_tonnes,
       FLOOR(SUM(pr.energy_mwh) / 1000)       AS full_gwh,
       CEIL(SUM(pr.energy_mwh) / 1000)        AS gwh_rounded_up
FROM production_record pr
JOIN power_plant p   ON pr.plant_id = p.plant_id
JOIN energy_source s ON p.source_id = s.source_id
GROUP BY s.source_name
ORDER BY co2_avoided_tonnes DESC;

-- Q14 | Capacity factor rating of each plant (subquery in FROM, CASE) | Performance benchmarking over 4,344 hours (H1 2026)
SELECT plant_name, source_name, capacity_mw, capacity_factor_pct,
       CASE WHEN capacity_factor_pct >= 30 THEN 'High'
            WHEN capacity_factor_pct >= 20 THEN 'Medium'
            ELSE 'Low' END AS rating
FROM (SELECT p.plant_name, s.source_name, p.capacity_mw,
             ROUND(SUM(pr.energy_mwh) / (p.capacity_mw * 4344.0) * 100, 1) AS capacity_factor_pct
      FROM production_record pr
      JOIN power_plant p   ON pr.plant_id = p.plant_id
      JOIN energy_source s ON p.source_id = s.source_id
      GROUP BY p.plant_name, s.source_name, p.capacity_mw) t
ORDER BY capacity_factor_pct DESC;

-- Q15 | Maintenance cost per plant (3-table LEFT JOIN, COALESCE, SUM) | Budget control
SELECT p.plant_name,
       COUNT(m.maintenance_id)          AS jobs,
       COALESCE(SUM(m.cost), 0)         AS total_cost_eur,
       COALESCE(TO_CHAR(MAX(m.maintenance_date), 'YYYY-MM-DD'), 'none') AS last_job
FROM power_plant p
LEFT JOIN equipment e        ON p.plant_id = e.plant_id
LEFT JOIN maintenance_log m  ON e.equipment_id = m.equipment_id
GROUP BY p.plant_name
ORDER BY total_cost_eur DESC;

-- Q16 | Ranking of plants inside each energy source (window function RANK) | Compare like with like
SELECT s.source_name, p.plant_name,
       ROUND(SUM(pr.energy_mwh), 1) AS total_mwh,
       RANK() OVER (PARTITION BY s.source_name ORDER BY SUM(pr.energy_mwh) DESC) AS rank_in_source
FROM production_record pr
JOIN power_plant p   ON pr.plant_id = p.plant_id
JOIN energy_source s ON p.source_id = s.source_id
GROUP BY s.source_name, p.plant_name
ORDER BY s.source_name, rank_in_source;

-- Q17 | Regions by plants and customers (set operators INTERSECT, EXCEPT, UNION) | Market coverage
SELECT region_name, 'Plants and customers' AS coverage
FROM region
WHERE region_id IN (SELECT region_id FROM power_plant INTERSECT SELECT region_id FROM customer)
UNION
SELECT region_name, 'Customers only'
FROM region
WHERE region_id IN (SELECT region_id FROM customer EXCEPT SELECT region_id FROM power_plant)
UNION
SELECT region_name, 'Plants only'
FROM region
WHERE region_id IN (SELECT region_id FROM power_plant EXCEPT SELECT region_id FROM customer)
ORDER BY region_name;

-- Q18 | Customers spending more than the average customer (nested subquery, HAVING) | Key-account list
SELECT c.customer_name, c.customer_type,
       ROUND(SUM(s.energy_mwh * s.price_per_mwh), 2) AS total_spent_eur
FROM customer c
JOIN energy_sale s ON c.customer_id = s.customer_id
GROUP BY c.customer_name, c.customer_type
HAVING SUM(s.energy_mwh * s.price_per_mwh) >
       (SELECT AVG(customer_total)
        FROM (SELECT SUM(energy_mwh * price_per_mwh) AS customer_total
              FROM energy_sale GROUP BY customer_id) x)
ORDER BY total_spent_eur DESC;

-- Q19 | Ten largest unpaid invoices (3-table JOIN, IN, calculated column, LIMIT) | Credit control
SELECT s.sale_id, c.customer_name, p.plant_name, s.sale_date,
       ROUND(s.energy_mwh * s.price_per_mwh, 2) AS amount_eur,
       s.payment_status
FROM energy_sale s
JOIN customer c    ON s.customer_id = c.customer_id
JOIN power_plant p ON s.plant_id = p.plant_id
WHERE s.payment_status IN ('Pending', 'Overdue')
ORDER BY amount_eur DESC
LIMIT 10;
