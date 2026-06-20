-- ============================================================
-- Pizza Runner SQL Case Study
-- Solutions — 8 Week SQL Challenge, Case Study #2
-- ============================================================
-- Run pizza_runner_setup.sql first to create the database,
-- raw tables, and the cleaned tables referenced below.
--
-- "Successful" / "delivered" pizzas throughout = orders where
-- runner_orders_clean.cancellation IS NULL.
-- ============================================================

USE pizza_runner;

-- ============================================================
-- SECTION A: PIZZA METRICS
-- ============================================================

-- ============================================================
-- A1. How many pizzas were ordered?
-- ============================================================
SELECT COUNT(*) AS pizzas_ordered
FROM customer_orders_clean;


-- ============================================================
-- A2. How many unique customer orders were made?
-- ============================================================
SELECT COUNT(DISTINCT order_id) AS unique_orders
FROM customer_orders_clean;


-- ============================================================
-- A3. How many successful orders were delivered by each runner?
-- ============================================================
SELECT
    runner_id,
    COUNT(DISTINCT order_id) AS successful_orders
FROM runner_orders_clean
WHERE cancellation IS NULL
GROUP BY runner_id
ORDER BY runner_id;


-- ============================================================
-- A4. How many of each type of pizza was delivered?
-- ============================================================
SELECT
    pn.pizza_name,
    COUNT(*) AS pizzas_delivered
FROM customer_orders_clean co
JOIN runner_orders_clean ro
    ON co.order_id = ro.order_id
JOIN pizza_names pn
    ON co.pizza_id = pn.pizza_id
WHERE ro.cancellation IS NULL
GROUP BY pn.pizza_name;


-- ============================================================
-- A5. How many Vegetarian and Meatlovers were ordered by
--     each customer?
-- ============================================================
SELECT
    co.customer_id,
    pn.pizza_name,
    COUNT(*) AS pizza_count
FROM customer_orders_clean co
JOIN pizza_names pn
    ON co.pizza_id = pn.pizza_id
GROUP BY co.customer_id, pn.pizza_name
ORDER BY co.customer_id, pn.pizza_name;


-- ============================================================
-- A6. What was the maximum number of pizzas delivered in a
--     single order?
-- ============================================================
SELECT
    co.order_id,
    COUNT(*) AS pizza_count
FROM customer_orders_clean co
JOIN runner_orders_clean ro
    ON co.order_id = ro.order_id
WHERE ro.cancellation IS NULL
GROUP BY co.order_id
ORDER BY pizza_count DESC
LIMIT 1;


-- ============================================================
-- A7. For each customer, how many delivered pizzas had at
--     least 1 change, and how many had no changes?
--     ("change" = a non-null exclusion or extra)
-- ============================================================
SELECT
    co.customer_id,
    SUM(CASE WHEN co.exclusions IS NOT NULL OR co.extras IS NOT NULL THEN 1 ELSE 0 END) AS at_least_1_change,
    SUM(CASE WHEN co.exclusions IS NULL AND co.extras IS NULL THEN 1 ELSE 0 END) AS no_changes
FROM customer_orders_clean co
JOIN runner_orders_clean ro
    ON co.order_id = ro.order_id
WHERE ro.cancellation IS NULL
GROUP BY co.customer_id
ORDER BY co.customer_id;


-- ============================================================
-- A8. How many pizzas were delivered that had both exclusions
--     and extras?
-- ============================================================
SELECT COUNT(*) AS pizzas_with_exclusions_and_extras
FROM customer_orders_clean co
JOIN runner_orders_clean ro
    ON co.order_id = ro.order_id
WHERE ro.cancellation IS NULL
    AND co.exclusions IS NOT NULL
    AND co.extras IS NOT NULL;


-- ============================================================
-- A9. What was the total volume of pizzas ordered for each
--     hour of the day?
-- ============================================================
SELECT
    HOUR(order_time) AS order_hour,
    COUNT(*) AS pizza_volume
FROM customer_orders_clean
GROUP BY order_hour
ORDER BY order_hour;


-- ============================================================
-- A10. What was the volume of orders for each day of the week?
-- ============================================================
SELECT
    DAYNAME(order_time) AS order_day,
    COUNT(*) AS pizza_volume
FROM customer_orders_clean
GROUP BY order_day
ORDER BY FIELD(order_day, 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday');


-- ============================================================
-- SECTION B: RUNNER AND CUSTOMER EXPERIENCE
-- ============================================================

-- ============================================================
-- B1. How many runners signed up for each 1-week period?
--     (week 1 starts 2021-01-01)
-- ============================================================
SELECT
    DATE_ADD('2021-01-01', INTERVAL FLOOR(DATEDIFF(registration_date, '2021-01-01') / 7) * 7 DAY) AS week_start,
    COUNT(*) AS runner_signups
FROM runners
GROUP BY week_start
ORDER BY week_start;


-- ============================================================
-- B2. What was the average time in minutes it took for each
--     runner to arrive at HQ to pick up the order?
-- ============================================================
WITH order_level AS (
    SELECT DISTINCT order_id, order_time
    FROM customer_orders_clean
)
SELECT
    ro.runner_id,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, ol.order_time, ro.pickup_time)), 0) AS avg_pickup_minutes
FROM runner_orders_clean ro
JOIN order_level ol
    ON ro.order_id = ol.order_id
WHERE ro.pickup_time IS NOT NULL
GROUP BY ro.runner_id
ORDER BY ro.runner_id;


-- ============================================================
-- B3. Is there a relationship between the number of pizzas in
--     an order and how long the order takes to prepare?
-- ============================================================
WITH order_level AS (
    SELECT order_id, order_time, COUNT(*) AS pizza_count
    FROM customer_orders_clean
    GROUP BY order_id, order_time
)
SELECT
    ol.pizza_count,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, ol.order_time, ro.pickup_time)), 1) AS avg_prep_minutes
FROM order_level ol
JOIN runner_orders_clean ro
    ON ol.order_id = ro.order_id
WHERE ro.pickup_time IS NOT NULL
GROUP BY ol.pizza_count
ORDER BY ol.pizza_count;


-- ============================================================
-- B4. What was the average distance travelled for each
--     customer?
-- ============================================================
WITH order_level AS (
    SELECT DISTINCT order_id, customer_id
    FROM customer_orders_clean
)
SELECT
    ol.customer_id,
    ROUND(AVG(ro.distance_km), 1) AS avg_distance_km
FROM order_level ol
JOIN runner_orders_clean ro
    ON ol.order_id = ro.order_id
WHERE ro.distance_km IS NOT NULL
GROUP BY ol.customer_id
ORDER BY ol.customer_id;


-- ============================================================
-- B5. What was the difference between the longest and
--     shortest delivery times for all orders?
-- ============================================================
SELECT MAX(duration_mins) - MIN(duration_mins) AS delivery_time_range_minutes
FROM runner_orders_clean
WHERE duration_mins IS NOT NULL;


-- ============================================================
-- B6. What was the average speed for each runner for each
--     delivery, and is there a trend?
-- ============================================================
SELECT
    runner_id,
    order_id,
    distance_km,
    duration_mins,
    ROUND(distance_km / (duration_mins / 60), 1) AS avg_speed_kmh
FROM runner_orders_clean
WHERE distance_km IS NOT NULL
    AND duration_mins IS NOT NULL
    AND duration_mins > 0
ORDER BY runner_id, order_id;


-- ============================================================
-- B7. What is the successful delivery percentage for each
--     runner?
-- ============================================================
SELECT
    runner_id,
    ROUND(100 * SUM(CASE WHEN cancellation IS NULL THEN 1 ELSE 0 END) / COUNT(*), 0) AS success_pct
FROM runner_orders_clean
GROUP BY runner_id
ORDER BY runner_id;


-- ============================================================
-- SECTION C: INGREDIENT OPTIMISATION
-- ============================================================

-- ============================================================
-- C1. What are the standard ingredients for each pizza?
-- ============================================================
SELECT
    pn.pizza_name,
    GROUP_CONCAT(pt.topping_name ORDER BY pt.topping_name SEPARATOR ', ') AS standard_toppings
FROM pizza_recipes_clean prc
JOIN pizza_names pn
    ON prc.pizza_id = pn.pizza_id
JOIN pizza_toppings pt
    ON prc.topping_id = pt.topping_id
GROUP BY pn.pizza_name;


-- ============================================================
-- C2. What was the most commonly added extra?
-- ============================================================
SELECT
    pt.topping_name,
    COUNT(*) AS times_added
FROM customer_orders_extras_split ces
JOIN pizza_toppings pt
    ON ces.topping_id = pt.topping_id
GROUP BY pt.topping_name
ORDER BY times_added DESC
LIMIT 1;


-- ============================================================
-- C3. What was the most common exclusion?
-- ============================================================
SELECT
    pt.topping_name,
    COUNT(*) AS times_excluded
FROM customer_orders_exclusions_split ces
JOIN pizza_toppings pt
    ON ces.topping_id = pt.topping_id
GROUP BY pt.topping_name
ORDER BY times_excluded DESC
LIMIT 1;


-- ============================================================
-- C4. Generate an order item for each record in
--     customer_orders, e.g.:
--       'Meatlovers'
--       'Meatlovers - Exclude Beef'
--       'Meatlovers - Extra Bacon'
--       'Meatlovers - Exclude Cheese, Bacon - Extra Mushroom, Peppers'
-- ============================================================
WITH exclusion_names AS (
    SELECT
        ces.row_id,
        GROUP_CONCAT(pt.topping_name ORDER BY ces.list_position SEPARATOR ', ') AS names
    FROM customer_orders_exclusions_split ces
    JOIN pizza_toppings pt
        ON ces.topping_id = pt.topping_id
    GROUP BY ces.row_id
),
extra_names AS (
    SELECT
        ces.row_id,
        GROUP_CONCAT(pt.topping_name ORDER BY ces.list_position SEPARATOR ', ') AS names
    FROM customer_orders_extras_split ces
    JOIN pizza_toppings pt
        ON ces.topping_id = pt.topping_id
    GROUP BY ces.row_id
)
SELECT
    co.row_id,
    co.order_id,
    CONCAT(
        pn.pizza_name,
        CASE WHEN en.names IS NOT NULL THEN CONCAT(' - Exclude ', en.names) ELSE '' END,
        CASE WHEN xn.names IS NOT NULL THEN CONCAT(' - Extra ', xn.names) ELSE '' END
    ) AS order_item
FROM customer_orders_clean co
JOIN pizza_names pn
    ON co.pizza_id = pn.pizza_id
LEFT JOIN exclusion_names en
    ON co.row_id = en.row_id
LEFT JOIN extra_names xn
    ON co.row_id = xn.row_id
ORDER BY co.row_id;


-- ============================================================
-- C5. Generate an alphabetically ordered, comma-separated
--     ingredient list for each pizza order, prefixing any
--     ingredient that appears twice (standard topping that
--     was ALSO added as an extra) with "2x".
--     e.g. "Meatlovers: 2xBacon, Beef, ... , Salami"
-- ============================================================
WITH base_toppings AS (
    -- standard recipe toppings, minus anything excluded
    SELECT co.row_id, prc.topping_id
    FROM customer_orders_clean co
    JOIN pizza_recipes_clean prc
        ON co.pizza_id = prc.pizza_id
    WHERE NOT EXISTS (
        SELECT 1
        FROM customer_orders_exclusions_split ex
        WHERE ex.row_id = co.row_id
            AND ex.topping_id = prc.topping_id
    )
),
all_toppings AS (
    SELECT row_id, topping_id FROM base_toppings
    UNION ALL
    SELECT row_id, topping_id FROM customer_orders_extras_split
),
topping_quantities AS (
    SELECT row_id, topping_id, COUNT(*) AS qty
    FROM all_toppings
    GROUP BY row_id, topping_id
)
SELECT
    co.row_id,
    co.order_id,
    CONCAT(
        pn.pizza_name, ': ',
        GROUP_CONCAT(
            CONCAT(CASE WHEN tq.qty = 2 THEN '2x' ELSE '' END, pt.topping_name)
            ORDER BY pt.topping_name SEPARATOR ', '
        )
    ) AS ingredient_list
FROM topping_quantities tq
JOIN customer_orders_clean co
    ON tq.row_id = co.row_id
JOIN pizza_names pn
    ON co.pizza_id = pn.pizza_id
JOIN pizza_toppings pt
    ON tq.topping_id = pt.topping_id
GROUP BY co.row_id, co.order_id, pn.pizza_name
ORDER BY co.row_id;


-- ============================================================
-- C6. What is the total quantity of each ingredient used in
--     all DELIVERED pizzas, sorted by most frequent first?
-- ============================================================
WITH delivered_pizzas AS (
    SELECT co.row_id, co.pizza_id
    FROM customer_orders_clean co
    JOIN runner_orders_clean ro
        ON co.order_id = ro.order_id
    WHERE ro.cancellation IS NULL
),
base_toppings AS (
    SELECT dp.row_id, prc.topping_id
    FROM delivered_pizzas dp
    JOIN pizza_recipes_clean prc
        ON dp.pizza_id = prc.pizza_id
    WHERE NOT EXISTS (
        SELECT 1
        FROM customer_orders_exclusions_split ex
        WHERE ex.row_id = dp.row_id
            AND ex.topping_id = prc.topping_id
    )
),
extra_toppings AS (
    SELECT ex.row_id, ex.topping_id
    FROM customer_orders_extras_split ex
    JOIN delivered_pizzas dp
        ON ex.row_id = dp.row_id
),
all_toppings AS (
    SELECT row_id, topping_id FROM base_toppings
    UNION ALL
    SELECT row_id, topping_id FROM extra_toppings
)
SELECT
    pt.topping_name,
    COUNT(*) AS total_quantity
FROM all_toppings at
JOIN pizza_toppings pt
    ON at.topping_id = pt.topping_id
GROUP BY pt.topping_name
ORDER BY total_quantity DESC;


-- ============================================================
-- SECTION D: PRICING AND RATINGS
-- ============================================================

-- ============================================================
-- D1. If a Meatlovers pizza costs $12 and a Vegetarian costs
--     $10, with no charge for changes, how much money has
--     Pizza Runner made (delivered pizzas, no delivery fees)?
-- ============================================================
SELECT
    SUM(CASE WHEN pn.pizza_name = 'Meatlovers' THEN 12 ELSE 10 END) AS total_revenue
FROM customer_orders_clean co
JOIN runner_orders_clean ro
    ON co.order_id = ro.order_id
JOIN pizza_names pn
    ON co.pizza_id = pn.pizza_id
WHERE ro.cancellation IS NULL;


-- ============================================================
-- D2. What if there was also a $1 charge for every extra
--     topping added (e.g. extra cheese is $1)?
-- ============================================================
WITH extras_count AS (
    SELECT co.row_id, COUNT(ex.topping_id) AS extra_count
    FROM customer_orders_clean co
    LEFT JOIN customer_orders_extras_split ex
        ON co.row_id = ex.row_id
    GROUP BY co.row_id
)
SELECT
    SUM((CASE WHEN pn.pizza_name = 'Meatlovers' THEN 12 ELSE 10 END) + ec.extra_count) AS total_revenue_with_extras
FROM customer_orders_clean co
JOIN runner_orders_clean ro
    ON co.order_id = ro.order_id
JOIN pizza_names pn
    ON co.pizza_id = pn.pizza_id
JOIN extras_count ec
    ON co.row_id = ec.row_id
WHERE ro.cancellation IS NULL;


-- ============================================================
-- D3. Design a ratings table and insert a rating (1-5) for
--     each successful delivery.
--     Self-generated rating data, as instructed by the question
--     (no rating data is provided in the original dataset).
-- ============================================================
DROP TABLE IF EXISTS runner_ratings;

CREATE TABLE runner_ratings (
    order_id  INT PRIMARY KEY,
    runner_id INT,
    rating    TINYINT CHECK (rating BETWEEN 1 AND 5)
);

-- Only successfully delivered orders (cancellation IS NULL) can
-- be rated: order_ids 1, 2, 3, 4, 5, 7, 8, 10.
INSERT INTO runner_ratings (order_id, runner_id, rating) VALUES
    (1,  1, 5),
    (2,  1, 4),
    (3,  1, 5),
    (4,  2, 3),
    (5,  3, 4),
    (7,  2, 5),
    (8,  2, 4),
    (10, 1, 5);

SELECT * FROM runner_ratings ORDER BY order_id;


-- ============================================================
-- D4. Join everything together for successful deliveries:
--     customer_id, order_id, runner_id, rating, order_time,
--     pickup_time, time between order and pickup, delivery
--     duration, average speed, and total pizzas in the order.
-- ============================================================
WITH order_level AS (
    SELECT order_id, customer_id, order_time, COUNT(*) AS total_pizzas
    FROM customer_orders_clean
    GROUP BY order_id, customer_id, order_time
)
SELECT
    ol.customer_id,
    ol.order_id,
    ro.runner_id,
    rr.rating,
    ol.order_time,
    ro.pickup_time,
    TIMESTAMPDIFF(MINUTE, ol.order_time, ro.pickup_time) AS order_to_pickup_minutes,
    ro.duration_mins AS delivery_duration_minutes,
    ROUND(ro.distance_km / (ro.duration_mins / 60), 1) AS avg_speed_kmh,
    ol.total_pizzas
FROM order_level ol
JOIN runner_orders_clean ro
    ON ol.order_id = ro.order_id
JOIN runner_ratings rr
    ON ol.order_id = rr.order_id
WHERE ro.cancellation IS NULL
ORDER BY ol.order_id;


-- ============================================================
-- D5. Meatlovers = $12, Vegetarian = $10 (fixed, no charge for
--     extras), and each runner is paid $0.30/km. How much
--     money is left over after paying runners?
-- ============================================================
WITH revenue AS (
    SELECT SUM(CASE WHEN pn.pizza_name = 'Meatlovers' THEN 12 ELSE 10 END) AS total_revenue
    FROM customer_orders_clean co
    JOIN runner_orders_clean ro
        ON co.order_id = ro.order_id
    JOIN pizza_names pn
        ON co.pizza_id = pn.pizza_id
    WHERE ro.cancellation IS NULL
),
runner_cost AS (
    SELECT SUM(distance_km) * 0.30 AS total_runner_cost
    FROM runner_orders_clean
    WHERE cancellation IS NULL
)
SELECT
    revenue.total_revenue,
    runner_cost.total_runner_cost,
    revenue.total_revenue - runner_cost.total_runner_cost AS net_revenue
FROM revenue, runner_cost;


-- ============================================================
-- SECTION E: BONUS QUESTION
-- ============================================================

-- ============================================================
-- E1. If Danny adds a new "Supreme" pizza with every topping,
--     show the INSERT statements needed to add it to the menu.
-- ============================================================
INSERT INTO pizza_names (pizza_id, pizza_name) VALUES
    (3, 'Supreme');

INSERT INTO pizza_recipes (pizza_id, toppings) VALUES
    (3, '1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12');

INSERT INTO pizza_recipes_clean (pizza_id, topping_id)
SELECT 3, topping_id
FROM pizza_toppings;

-- Confirm the new pizza and its full topping list
SELECT
    pn.pizza_name,
    GROUP_CONCAT(pt.topping_name ORDER BY pt.topping_name SEPARATOR ', ') AS standard_toppings
FROM pizza_recipes_clean prc
JOIN pizza_names pn
    ON prc.pizza_id = pn.pizza_id
JOIN pizza_toppings pt
    ON prc.topping_id = pt.topping_id
WHERE pn.pizza_id = 3
GROUP BY pn.pizza_name;
