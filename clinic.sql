SELECT * FROM booking_system.expenses;
use clinic_system;
show tables;
-- Create clinics
CREATE TABLE clinics (
    cid         VARCHAR(50) PRIMARY KEY,
    clinic_name VARCHAR(100),
    city        VARCHAR(100),
    state       VARCHAR(100),
    country     VARCHAR(100)
);

-- Create customer
CREATE TABLE customer (
    uid    VARCHAR(50) PRIMARY KEY,
    name   VARCHAR(100),
    mobile VARCHAR(20)
);

-- Create clinic_sales
CREATE TABLE clinic_sales (
    oid          VARCHAR(50) PRIMARY KEY,
    uid          VARCHAR(50) REFERENCES customer(uid),
    cid          VARCHAR(50) REFERENCES clinics(cid),
    amount       NUMERIC(10,2),
    datetime     TIMESTAMP,
    sales_channel VARCHAR(50)
);

-- Create expenses
CREATE TABLE expenses (
    eid         VARCHAR(50) PRIMARY KEY,
    cid         VARCHAR(50) REFERENCES clinics(cid),
    description TEXT,
    amount      NUMERIC(10,2),
    datetime    TIMESTAMP
);


-- Insert clinics
INSERT INTO clinics VALUES
('cnc-001', 'HealthFirst',   'Mumbai',    'Maharashtra', 'India'),
('cnc-002', 'CareWell',      'Mumbai',    'Maharashtra', 'India'),
('cnc-003', 'MediLife',      'Delhi',     'Delhi',       'India'),
('cnc-004', 'CurePlus',      'Delhi',     'Delhi',       'India'),
('cnc-005', 'WellnessHub',   'Bangalore', 'Karnataka',   'India');

-- Insert customers
INSERT INTO customer VALUES
('cust-001', 'Amit Shah',    '9800000001'),
('cust-002', 'Neha Gupta',   '9800000002'),
('cust-003', 'Rohan Mehra',  '9800000003'),
('cust-004', 'Sunita Rao',   '9800000004'),
('cust-005', 'Karan Patel',  '9800000005');

-- Insert clinic_sales
INSERT INTO clinic_sales VALUES
('ord-001', 'cust-001', 'cnc-001', 24999, '2021-01-10 10:00:00', 'online'),
('ord-002', 'cust-002', 'cnc-001', 15000, '2021-01-15 11:00:00', 'offline'),
('ord-003', 'cust-003', 'cnc-002', 8000,  '2021-01-20 12:00:00', 'online'),
('ord-004', 'cust-001', 'cnc-003', 32000, '2021-02-05 09:00:00', 'sodat'),
('ord-005', 'cust-004', 'cnc-003', 18000, '2021-02-14 14:00:00', 'offline'),
('ord-006', 'cust-005', 'cnc-004', 45000, '2021-02-20 16:00:00', 'online'),
('ord-007', 'cust-002', 'cnc-005', 12000, '2021-03-05 08:00:00', 'sodat'),
('ord-008', 'cust-003', 'cnc-001', 27000, '2021-03-18 13:00:00', 'offline'),
('ord-009', 'cust-001', 'cnc-002', 9500,  '2021-03-25 15:00:00', 'online'),
('ord-010', 'cust-004', 'cnc-004', 55000, '2021-04-10 10:00:00', 'sodat');

-- Insert expenses
INSERT INTO expenses VALUES
('exp-001', 'cnc-001', 'Staff salaries',      50000, '2021-01-31 00:00:00'),
('exp-002', 'cnc-001', 'Medical supplies',     8000,  '2021-01-15 00:00:00'),
('exp-003', 'cnc-002', 'Rent',                 20000, '2021-01-01 00:00:00'),
('exp-004', 'cnc-003', 'Equipment maintenance',15000, '2021-02-10 00:00:00'),
('exp-005', 'cnc-004', 'Staff salaries',       40000, '2021-02-28 00:00:00'),
('exp-006', 'cnc-005', 'Utilities',            5000,  '2021-03-15 00:00:00'),
('exp-007', 'cnc-001', 'Staff salaries',       50000, '2021-03-31 00:00:00'),
('exp-008', 'cnc-002', 'Medical supplies',     3000,  '2021-03-20 00:00:00'),
('exp-009', 'cnc-004', 'Rent',                 25000, '2021-04-01 00:00:00');

---- Find the revenue we got from each sales channel in a given year

SELECT 
  sales_channel,
  SUM(amount) AS total_revenue
FROM clinic_sales
WHERE EXTRACT(YEAR FROM datetime) = 2021
GROUP BY sales_channel
ORDER BY total_revenue DESC;
--- Find top 10 the most valuable customers for a given year
SELECT 
  cs.uid,
  c.name,
  SUM(cs.amount) AS total_spent
FROM clinic_sales cs
JOIN customer c ON cs.uid = c.uid
WHERE EXTRACT(YEAR FROM cs.datetime) = 2021
GROUP BY cs.uid, c.name
ORDER BY total_spent DESC
LIMIT 10;
--- Find month wise revenue, expense, profit , status (profitable / not-profitable) for a given year
WITH monthly_revenue AS (
  SELECT 
    EXTRACT(MONTH FROM datetime) AS month,
    SUM(amount) AS revenue
  FROM clinic_sales
  WHERE EXTRACT(YEAR FROM datetime) = 2021
  GROUP BY month
),
monthly_expense AS (
  SELECT 
    EXTRACT(MONTH FROM datetime) AS month,
    SUM(amount) AS expense
  FROM expenses
  WHERE EXTRACT(YEAR FROM datetime) = 2021
  GROUP BY month
)
SELECT 
  r.month,
  r.revenue,
  e.expense,
  (r.revenue - e.expense)                          AS profit,
  CASE WHEN (r.revenue - e.expense) > 0 
       THEN 'Profitable' 
       ELSE 'Not Profitable' 
  END AS status
FROM monthly_revenue r
JOIN monthly_expense e ON r.month = e.month
ORDER BY r.month;

--- For each city find the most profitable clinic for a given month
WITH clinic_profit AS (
  SELECT 
    cl.cid, cl.clinic_name, cl.city,
    EXTRACT(MONTH FROM cs.datetime) AS month,
    SUM(cs.amount) AS revenue
  FROM clinic_sales cs
  JOIN clinics cl ON cs.cid = cl.cid
  WHERE EXTRACT(YEAR FROM cs.datetime) = 2021
  GROUP BY cl.cid, cl.clinic_name, cl.city, month
),
ranked AS (
  SELECT *,
    RANK() OVER (PARTITION BY city, month ORDER BY revenue DESC) AS rn
  FROM clinic_profit
)
SELECT month, city, clinic_name, revenue
FROM ranked
WHERE rn = 1
ORDER BY month, city;

----  For each state find the second least profitable clinic for a given month
 WITH clinic_profit AS (
  SELECT 
    cl.cid, cl.clinic_name, cl.state,
    EXTRACT(MONTH FROM cs.datetime) AS month,
    COALESCE(SUM(cs.amount), 0) - COALESCE(SUM(e.amount), 0) AS profit
  FROM clinics cl
  LEFT JOIN clinic_sales cs ON cl.cid = cs.cid
    AND EXTRACT(YEAR FROM cs.datetime) = 2021
  LEFT JOIN expenses e ON cl.cid = e.cid
    AND EXTRACT(YEAR FROM e.datetime) = 2021
  GROUP BY cl.cid, cl.clinic_name, cl.state, month
),
ranked AS (
  SELECT *,
    DENSE_RANK() OVER (PARTITION BY state, month ORDER BY profit ASC) AS dr
  FROM clinic_profit
  WHERE month IS NOT NULL
)
SELECT month, state, clinic_name, profit
FROM ranked
WHERE dr = 2
ORDER BY month, state;