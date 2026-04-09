show databases;
use booking_system;
1. For every user in the system, get the user_id and last booked room_no
 SELECT user_id, room_no
FROM (
  SELECT 
    user_id,
    room_no,
    ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY booking_date DESC) AS rn
  FROM bookings
) ranked
WHERE rn = 1;

2. Get booking_id and total billing amount of every booking created in November, 2021
SELECT 
  bc.booking_id,
  SUM(i.item_rate * bc.item_quantity) AS total_billing_amount
FROM booking_commercials bc
JOIN items i ON bc.item_id = i.item_id
WHERE EXTRACT(YEAR FROM bc.bill_date) = 2021
  AND EXTRACT(MONTH FROM bc.bill_date) = 11
GROUP BY bc.booking_id;

3. Get bill_id and bill amount of all the bills raised in October, 2021 having bill amount >1000

SELECT 
  bc.bill_id,
  SUM(i.item_rate * bc.item_quantity) AS bill_amount
FROM booking_commercials bc
JOIN items i ON bc.item_id = i.item_id
WHERE EXTRACT(YEAR FROM bc.bill_date) = 2021
  AND EXTRACT(MONTH FROM bc.bill_date) = 10
GROUP BY bc.bill_id
HAVING SUM(i.item_rate * bc.item_quantity) > 1000;

4. Determine the most ordered and least ordered item of each month of year 2021
WITH monthly_orders AS (
  SELECT 
    EXTRACT(MONTH FROM bc.bill_date) AS month,
    bc.item_id,
    i.item_name,
    SUM(bc.item_quantity) AS total_qty
  FROM booking_commercials bc
  JOIN items i ON bc.item_id = i.item_id
  WHERE EXTRACT(YEAR FROM bc.bill_date) = 2021
  GROUP BY month, bc.item_id, i.item_name
),
ranked AS (
  SELECT *,
    RANK() OVER (PARTITION BY month ORDER BY total_qty DESC) AS rank_most,
    RANK() OVER (PARTITION BY month ORDER BY total_qty ASC)  AS rank_least
  FROM monthly_orders
)
SELECT month, item_name, total_qty,
  CASE WHEN rank_most  = 1 THEN 'Most Ordered'
       WHEN rank_least = 1 THEN 'Least Ordered'
  END AS order_status
FROM ranked
WHERE rank_most = 1 OR rank_least = 1
ORDER BY month;

5. Find the customers with the second highest bill value of each month of year 2021

WITH customer_bills AS (
  SELECT 
    u.user_id,
    u.name,
    EXTRACT(MONTH FROM bc.bill_date) AS month,
    SUM(i.item_rate * bc.item_quantity) AS total_bill
  FROM bookings b
  JOIN users u ON b.user_id = u.user_id
  JOIN booking_commercials bc ON b.booking_id = bc.booking_id
  JOIN items i ON bc.item_id = i.item_id
  WHERE EXTRACT(YEAR FROM bc.bill_date) = 2021
  GROUP BY u.user_id, u.name, month
),
ranked AS (
  SELECT *,
    DENSE_RANK() OVER (PARTITION BY month ORDER BY total_bill DESC) AS dr
  FROM customer_bills
)
SELECT month, user_id, name, total_bill
FROM ranked
WHERE dr = 2
ORDER BY month;
