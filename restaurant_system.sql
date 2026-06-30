-- ============================================================
--  RESTAURANT MANAGEMENT SYSTEM — PostgreSQL DBA Project
--  Database: restaurant_system
-- ============================================================


-- ============================================================
-- 1. DATABASE CREATION
-- ============================================================

-- Run in psql as superuser:
-- CREATE DATABASE restaurant_system;
-- \c restaurant_system


-- ============================================================
-- 2. TABLE CREATION  (Normalization: 1NF → 3NF applied)
-- ============================================================

-- customers (PK: customer_id)
CREATE TABLE customers (
    customer_id   SERIAL PRIMARY KEY,
    name          VARCHAR(100) NOT NULL,
    phone         VARCHAR(15) UNIQUE NOT NULL,
    email         VARCHAR(100) UNIQUE,
    created_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- employees (PK: employee_id)
CREATE TABLE employees (
    employee_id   SERIAL PRIMARY KEY,
    name          VARCHAR(100) NOT NULL,
    role          VARCHAR(50) NOT NULL,
    salary        NUMERIC(10,2) NOT NULL CHECK (salary > 0),
    hired_at      DATE DEFAULT CURRENT_DATE
);

-- menu_items (PK: item_id)
CREATE TABLE menu_items (
    item_id       SERIAL PRIMARY KEY,
    item_name     VARCHAR(100) NOT NULL,
    category      VARCHAR(50) NOT NULL,
    price         NUMERIC(8,2) NOT NULL CHECK (price >= 0),
    is_available  BOOLEAN DEFAULT TRUE
);

-- orders (PK: order_id | FK: customer_id, employee_id)
CREATE TABLE orders (
    order_id      SERIAL PRIMARY KEY,
    customer_id   INT REFERENCES customers(customer_id) ON DELETE SET NULL,
    employee_id   INT REFERENCES employees(employee_id) ON DELETE SET NULL,
    item_id       INT REFERENCES menu_items(item_id) ON DELETE SET NULL,
    quantity      INT NOT NULL CHECK (quantity > 0),
    total_amount  NUMERIC(10,2) DEFAULT 0,
    order_date    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    status        VARCHAR(20) DEFAULT 'pending'
);

-- payments (PK: payment_id | FK: order_id)
CREATE TABLE payments (
    payment_id    SERIAL PRIMARY KEY,
    order_id      INT REFERENCES orders(order_id) ON DELETE CASCADE,
    amount_paid   NUMERIC(10,2) NOT NULL,
    method        VARCHAR(30) DEFAULT 'cash',
    paid_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- audit log for deleted orders (used by trigger)
CREATE TABLE deleted_orders_log (
    log_id        SERIAL PRIMARY KEY,
    order_id      INT,
    customer_id   INT,
    total_amount  NUMERIC(10,2),
    deleted_at    TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- ============================================================
-- 3. INSERT QUERIES
-- ============================================================

INSERT INTO customers (name, phone, email) VALUES
  ('Ali Hassan',     '03001234567', 'ali@mail.com'),
  ('Sara Khan',      '03119876543', 'sara@mail.com'),
  ('Bilal Ahmed',    '03221112233', 'bilal@mail.com'),
  ('Fatima Noor',    '03334455667', 'fatima@mail.com'),
  ('Usman Tariq',    '03445566778', 'usman@mail.com'),
  ('Zara Malik',     '03556677889', 'zara@mail.com'),
  ('Hassan Raza',    '03667788990', 'hassan@mail.com');

INSERT INTO employees (name, role, salary) VALUES
  ('Kamran Ali',     'manager',   75000),
  ('Nida Shah',      'cashier',   35000),
  ('Tariq Hussain',  'chef',      45000),
  ('Sana Iqbal',     'cashier',   34000),
  ('Adeel Butt',     'chef',      46000),
  ('Rauf Mirza',     'waiter',    28000),
  ('Hina Javed',     'waiter',    27000);

INSERT INTO menu_items (item_name, category, price) VALUES
  ('Chicken Biryani',   'Main Course', 350.00),
  ('Beef Burger',       'Fast Food',   280.00),
  ('Mango Lassi',       'Drinks',       90.00),
  ('Garlic Naan',       'Bread',        60.00),
  ('Grilled Fish',      'Main Course', 420.00),
  ('Chocolate Cake',    'Dessert',     200.00),
  ('French Fries',      'Fast Food',   150.00);

INSERT INTO orders (customer_id, employee_id, item_id, quantity, status) VALUES
  (1, 2, 1, 2, 'completed'),
  (2, 4, 2, 1, 'completed'),
  (3, 2, 5, 1, 'completed'),
  (4, 4, 3, 3, 'pending'),
  (5, 2, 6, 2, 'completed'),
  (6, 4, 4, 4, 'pending'),
  (7, 2, 7, 2, 'completed');

-- Update totals manually before trigger is active
UPDATE orders SET total_amount = quantity * (SELECT price FROM menu_items WHERE item_id = orders.item_id);

INSERT INTO payments (order_id, amount_paid, method) VALUES
  (1, 700.00,  'cash'),
  (2, 280.00,  'card'),
  (3, 420.00,  'cash'),
  (5, 400.00,  'card'),
  (7, 300.00,  'cash'),
  (6, 240.00,  'cash'),
  (4, 270.00,  'card');


-- ============================================================
-- 4. BASIC SQL QUERIES
-- ============================================================

-- SELECT
SELECT * FROM customers;
SELECT item_name, price FROM menu_items WHERE is_available = TRUE;

-- WHERE
SELECT * FROM orders WHERE status = 'completed';

-- ORDER BY
SELECT name, salary FROM employees ORDER BY salary DESC;
SELECT item_name, price FROM menu_items ORDER BY price ASC;


-- ============================================================
-- 5. AGGREGATE FUNCTIONS
-- ============================================================

SELECT SUM(total_amount)  AS total_revenue    FROM orders WHERE status = 'completed';
SELECT COUNT(*)           AS total_orders      FROM orders;
SELECT AVG(salary)        AS avg_salary        FROM employees;
SELECT MAX(price)         AS most_expensive    FROM menu_items;
SELECT MIN(price)         AS cheapest_item     FROM menu_items;


-- ============================================================
-- 6. GROUP BY / HAVING
-- ============================================================

-- Orders per customer
SELECT customer_id, COUNT(*) AS order_count
FROM orders
GROUP BY customer_id
ORDER BY order_count DESC;

-- Categories with avg price > 100
SELECT category, AVG(price) AS avg_price
FROM menu_items
GROUP BY category
HAVING AVG(price) > 100;

-- Total revenue per employee (only those > 500)
SELECT employee_id, SUM(total_amount) AS handled
FROM orders
GROUP BY employee_id
HAVING SUM(total_amount) > 500;


-- ============================================================
-- 7. JOINS
-- ============================================================

-- INNER JOIN: orders with customer names + item names
SELECT o.order_id, c.name AS customer, m.item_name, o.quantity, o.total_amount
FROM orders o
INNER JOIN customers  c ON o.customer_id = c.customer_id
INNER JOIN menu_items m ON o.item_id     = m.item_id;

-- LEFT JOIN: all customers including those with no orders
SELECT c.name, o.order_id, o.status
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id;

-- RIGHT JOIN: all menu items including unordered ones
SELECT m.item_name, o.order_id, o.quantity
FROM orders o
RIGHT JOIN menu_items m ON o.item_id = m.item_id;


-- ============================================================
-- 8. VIEW
-- ============================================================

CREATE OR REPLACE VIEW v_order_summary AS
SELECT
    o.order_id,
    c.name        AS customer_name,
    m.item_name,
    o.quantity,
    o.total_amount,
    o.status,
    o.order_date
FROM orders o
JOIN customers  c ON o.customer_id = c.customer_id
JOIN menu_items m ON o.item_id     = m.item_id;

-- Usage:
SELECT * FROM v_order_summary WHERE status = 'completed';


-- ============================================================
-- 9. MATERIALIZED VIEW
-- ============================================================

CREATE MATERIALIZED VIEW mv_revenue_by_category AS
SELECT
    m.category,
    COUNT(o.order_id)    AS total_orders,
    SUM(o.total_amount)  AS total_revenue,
    AVG(o.total_amount)  AS avg_order_value
FROM orders o
JOIN menu_items m ON o.item_id = m.item_id
GROUP BY m.category;

-- Refresh when data changes:
REFRESH MATERIALIZED VIEW mv_revenue_by_category;

-- Usage:
SELECT * FROM mv_revenue_by_category ORDER BY total_revenue DESC;


-- ============================================================
-- 10. STORED PROCEDURES
-- ============================================================

-- Procedure 1: Place an order
CREATE OR REPLACE PROCEDURE place_order(
    p_customer_id INT,
    p_employee_id INT,
    p_item_id     INT,
    p_quantity    INT
)
LANGUAGE plpgsql AS $$
DECLARE
    v_price       NUMERIC(8,2);
    v_total       NUMERIC(10,2);
BEGIN
    SELECT price INTO v_price FROM menu_items WHERE item_id = p_item_id;
    v_total := v_price * p_quantity;

    INSERT INTO orders (customer_id, employee_id, item_id, quantity, total_amount, status)
    VALUES (p_customer_id, p_employee_id, p_item_id, p_quantity, v_total, 'pending');

    RAISE NOTICE 'Order placed. Total: %', v_total;
END;
$$;

-- Usage:
CALL place_order(1, 2, 3, 2);


-- Procedure 2: Update menu item price
CREATE OR REPLACE PROCEDURE update_menu_price(
    p_item_id  INT,
    p_new_price NUMERIC(8,2)
)
LANGUAGE plpgsql AS $$
BEGIN
    IF p_new_price < 0 THEN
        RAISE EXCEPTION 'Price cannot be negative.';
    END IF;
    UPDATE menu_items SET price = p_new_price WHERE item_id = p_item_id;
    RAISE NOTICE 'Price updated for item %.', p_item_id;
END;
$$;

-- Usage:
CALL update_menu_price(1, 380.00);


-- Procedure 3: Calculate total bill for an order
CREATE OR REPLACE PROCEDURE calculate_bill(p_order_id INT)
LANGUAGE plpgsql AS $$
DECLARE
    v_total NUMERIC(10,2);
BEGIN
    SELECT total_amount INTO v_total FROM orders WHERE order_id = p_order_id;
    RAISE NOTICE 'Total bill for order %: PKR %', p_order_id, v_total;
END;
$$;

-- Usage:
CALL calculate_bill(1);


-- ============================================================
-- 11. TRIGGERS
-- ============================================================

-- Trigger 1: Auto-calculate total_amount on insert
CREATE OR REPLACE FUNCTION fn_calc_total()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
    v_price NUMERIC(8,2);
BEGIN
    SELECT price INTO v_price FROM menu_items WHERE item_id = NEW.item_id;
    NEW.total_amount := v_price * NEW.quantity;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_auto_total
BEFORE INSERT ON orders
FOR EACH ROW EXECUTE FUNCTION fn_calc_total();


-- Trigger 2: Prevent negative price on menu_items
CREATE OR REPLACE FUNCTION fn_no_negative_price()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.price < 0 THEN
        RAISE EXCEPTION 'Price cannot be negative: %', NEW.price;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_no_negative_price
BEFORE INSERT OR UPDATE ON menu_items
FOR EACH ROW EXECUTE FUNCTION fn_no_negative_price();


-- Trigger 3: Log deleted orders
CREATE OR REPLACE FUNCTION fn_log_deleted_order()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN
    INSERT INTO deleted_orders_log (order_id, customer_id, total_amount)
    VALUES (OLD.order_id, OLD.customer_id, OLD.total_amount);
    RETURN OLD;
END;
$$;

CREATE TRIGGER trg_log_deleted
AFTER DELETE ON orders
FOR EACH ROW EXECUTE FUNCTION fn_log_deleted_order();


-- ============================================================
-- 12. ROLES & PRIVILEGES
-- ============================================================

-- Create roles
CREATE ROLE manager  LOGIN PASSWORD 'manager123';
CREATE ROLE cashier  LOGIN PASSWORD 'cashier123';
CREATE ROLE chef     LOGIN PASSWORD 'chef123';

-- Grant privileges
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO manager;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public               TO manager;

GRANT SELECT, INSERT ON orders, payments TO cashier;
GRANT SELECT ON menu_items, customers    TO cashier;

GRANT SELECT ON menu_items               TO chef;
GRANT SELECT ON orders                   TO chef;

-- Revoke privileges
REVOKE DELETE ON orders FROM cashier;
