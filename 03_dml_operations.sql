-- =====================================================================
-- Renewable Energy Management System | 03_dml_operations.sql
-- INSERT / UPDATE / DELETE operations run AFTER 02_data.sql
-- =====================================================================

-- ---------- INSERT ---------------------------------------------------
-- D1. Hire a new employee (reports to Plant Manager 3)
INSERT INTO employee (employee_id, first_name, last_name, email, job_title, salary, hire_date, plant_id, manager_id)
VALUES (17, 'Panayiotis', 'Loizou', 'panayiotis.loizou@renewco.com.cy', 'Junior Engineer', 2800.00, '2026-11-02', 6, 3);

-- D2. Register a test customer and one sale for it
INSERT INTO customer (customer_id, customer_name, customer_type, region_id, email, join_date)
VALUES (18, 'Test Customer Ltd', 'Commercial', 1, 'test@example.com', '2026-12-01');

INSERT INTO energy_sale (sale_id, customer_id, plant_id, sale_date, energy_mwh, price_per_mwh, payment_status)
VALUES (46, 18, 1, '2026-12-01', 120.0, 85.00, 'Pending');

-- D3. Insert a July production record that was entered by mistake (zero output, zero downtime)
INSERT INTO production_record (record_id, plant_id, record_date, energy_mwh, downtime_hours)
VALUES (73, 1, '2026-07-31', 0, 0);

-- ---------- UPDATE ---------------------------------------------------
-- D4. Correct the energy volume of the test sale
UPDATE energy_sale SET energy_mwh = 150.0 WHERE sale_id = 46;

-- D5. 5% salary increase for all maintenance technicians
UPDATE employee SET salary = ROUND(salary * 1.05, 2) WHERE job_title = 'Maintenance Technician';

-- D6. Pending invoices issued before 1 October 2026 become Overdue
UPDATE energy_sale SET payment_status = 'Overdue'
WHERE payment_status = 'Pending' AND sale_date < '2026-10-01';

-- D7. Mark the repaired inverter (equipment 3) as operational again
UPDATE equipment SET status = 'Operational' WHERE equipment_id = 3;

-- ---------- DELETE ---------------------------------------------------
-- D8. Remove the erroneous July production record
DELETE FROM production_record WHERE energy_mwh = 0 AND downtime_hours = 0;

-- D9. Remove the test sale first (child row), then the test customer (parent row)
DELETE FROM energy_sale WHERE sale_id = 46;
DELETE FROM customer    WHERE customer_id = 18;
