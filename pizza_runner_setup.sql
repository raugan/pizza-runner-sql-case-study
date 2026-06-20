-- ============================================================
-- Pizza Runner SQL Case Study
-- Database & Table Setup + Data Cleaning
-- ============================================================
-- Creates the pizza_runner database, all six source tables with
-- their raw (intentionally messy) data, and a cleaned/normalized
-- layer used by every query in pizza_runner_solutions.sql.
--
-- Data matches the official dataset from the 8 Week SQL
-- Challenge's DB Fiddle instance (PostgreSQL originally),
-- translated here to MySQL/MariaDB 8.0+/10.2+ syntax.
--
-- Run this script first, before pizza_runner_solutions.sql.
-- Requires recursive CTE support (MySQL 8.0+ / MariaDB 10.2+).
-- ============================================================

CREATE DATABASE IF NOT EXISTS pizza_runner;
USE pizza_runner;

-- ============================================================
-- PART 1: RAW SOURCE TABLES
-- These mirror the source data exactly, messy values included.
-- ============================================================

-- ------------------------------------------------------------
-- Table: runners
-- ------------------------------------------------------------
DROP TABLE IF EXISTS runners;

CREATE TABLE runners (
    runner_id         INT,
    registration_date DATE
);

INSERT INTO runners (runner_id, registration_date) VALUES
    (1, '2021-01-01'),
    (2, '2021-01-03'),
    (3, '2021-01-08'),
    (4, '2021-01-15');

-- ------------------------------------------------------------
-- Table: customer_orders
-- One row per pizza within an order. exclusions/extras are
-- comma-separated topping_id lists stored as raw text, with
-- inconsistent NULL representations ('', 'null', true NULL).
-- ------------------------------------------------------------
DROP TABLE IF EXISTS customer_orders;

CREATE TABLE customer_orders (
    order_id    INT,
    customer_id INT,
    pizza_id    INT,
    exclusions  VARCHAR(10),
    extras      VARCHAR(10),
    order_time  DATETIME
);

INSERT INTO customer_orders (order_id, customer_id, pizza_id, exclusions, extras, order_time) VALUES
    (1,  101, 1, '',     '',     '2020-01-01 18:05:02'),
    (2,  101, 1, '',     '',     '2020-01-01 19:00:52'),
    (3,  102, 1, '',     '',     '2020-01-02 23:51:23'),
    (3,  102, 2, '',     NULL,   '2020-01-02 23:51:23'),
    (4,  103, 1, '4',    '',     '2020-01-04 13:23:46'),
    (4,  103, 1, '4',    '',     '2020-01-04 13:23:46'),
    (4,  103, 2, '4',    '',     '2020-01-04 13:23:46'),
    (5,  104, 1, 'null', '1',    '2020-01-08 21:00:29'),
    (6,  101, 2, 'null', 'null', '2020-01-08 21:03:13'),
    (7,  105, 2, 'null', '1',    '2020-01-08 21:20:29'),
    (8,  102, 1, 'null', 'null', '2020-01-09 23:54:33'),
    (9,  103, 1, '4',    '1, 5', '2020-01-10 11:22:59'),
    (10, 104, 1, 'null', 'null', '2020-01-11 18:34:49'),
    (10, 104, 1, '2, 6',  '1, 4', '2020-01-11 18:34:49');

-- ------------------------------------------------------------
-- Table: runner_orders
-- Stored as text columns because the source values mix units
-- and formats ('20km' vs '23.4' vs '10', '32 minutes' vs
-- '20 mins' vs '40') and use three different "no value" markers
-- (empty string, the word null as text, and true NULL).
-- ------------------------------------------------------------
DROP TABLE IF EXISTS runner_orders;

CREATE TABLE runner_orders (
    order_id     INT,
    runner_id    INT,
    pickup_time  VARCHAR(19),
    distance     VARCHAR(10),
    duration     VARCHAR(10),
    cancellation VARCHAR(30)
);

INSERT INTO runner_orders (order_id, runner_id, pickup_time, distance, duration, cancellation) VALUES
    (1,  1, '2020-01-01 18:15:34', '20km',    '32 minutes', ''),
    (2,  1, '2020-01-01 19:10:54', '20km',    '27 minutes', ''),
    (3,  1, '2020-01-03 00:12:37', '13.4km',  '20 mins',    NULL),
    (4,  2, '2020-01-04 13:53:03', '23.4',    '40',         NULL),
    (5,  3, '2020-01-08 21:10:57', '10',      '15',         NULL),
    (6,  3, 'null',                'null',    'null',       'Restaurant Cancellation'),
    (7,  2, '2020-01-08 21:30:45', '25km',    '25mins',     'null'),
    (8,  2, '2020-01-10 00:15:02', '23.4 km', '15 minute',  'null'),
    (9,  2, 'null',                'null',    'null',       'Customer Cancellation'),
    (10, 1, '2020-01-11 18:50:20', '10km',    '10minutes',  'null');

-- ------------------------------------------------------------
-- Table: pizza_names
-- Note: the case study's question text refers to "Meat Lovers"
-- (with a space) as an example, but the actual source data
-- spells it "Meatlovers" (one word). This script preserves the
-- real data exactly, so query output uses "Meatlovers".
-- ------------------------------------------------------------
DROP TABLE IF EXISTS pizza_names;

CREATE TABLE pizza_names (
    pizza_id   INT,
    pizza_name VARCHAR(20)
);

INSERT INTO pizza_names (pizza_id, pizza_name) VALUES
    (1, 'Meatlovers'),
    (2, 'Vegetarian');

-- ------------------------------------------------------------
-- Table: pizza_recipes
-- Standard topping_id list (comma-separated text) per pizza.
-- ------------------------------------------------------------
DROP TABLE IF EXISTS pizza_recipes;

CREATE TABLE pizza_recipes (
    pizza_id INT,
    toppings VARCHAR(50)
);

INSERT INTO pizza_recipes (pizza_id, toppings) VALUES
    (1, '1, 2, 3, 4, 5, 6, 8, 10'),
    (2, '4, 6, 7, 9, 11, 12');

-- ------------------------------------------------------------
-- Table: pizza_toppings
-- ------------------------------------------------------------
DROP TABLE IF EXISTS pizza_toppings;

CREATE TABLE pizza_toppings (
    topping_id   INT,
    topping_name VARCHAR(20)
);

INSERT INTO pizza_toppings (topping_id, topping_name) VALUES
    (1,  'Bacon'),
    (2,  'BBQ Sauce'),
    (3,  'Beef'),
    (4,  'Cheese'),
    (5,  'Chicken'),
    (6,  'Mushrooms'),
    (7,  'Onions'),
    (8,  'Pepperoni'),
    (9,  'Peppers'),
    (10, 'Salami'),
    (11, 'Tomatoes'),
    (12, 'Tomato Sauce');


-- ============================================================
-- PART 2: DATA CLEANING
-- Builds a normalized layer on top of the raw tables above.
-- Every query in pizza_runner_solutions.sql reads from these
-- cleaned tables, never from the raw ones.
-- ============================================================

-- ------------------------------------------------------------
-- customer_orders_clean
-- - Adds a row_id surrogate key: order_id + pizza_id alone
--   isn't unique (e.g. order 4 contains two identical
--   Meatlovers rows), so individual pizza-level joins later
--   need a stable per-pizza identifier.
-- - Normalizes exclusions/extras: '', 'null', and real NULL
--   all become real NULL.
-- ------------------------------------------------------------
DROP TABLE IF EXISTS customer_orders_clean;

CREATE TABLE customer_orders_clean (
    row_id      INT AUTO_INCREMENT PRIMARY KEY,
    order_id    INT,
    customer_id INT,
    pizza_id    INT,
    exclusions  VARCHAR(10),
    extras      VARCHAR(10),
    order_time  DATETIME
);

INSERT INTO customer_orders_clean (order_id, customer_id, pizza_id, exclusions, extras, order_time)
SELECT
    order_id,
    customer_id,
    pizza_id,
    CASE WHEN exclusions IS NULL OR exclusions IN ('', 'null') THEN NULL ELSE exclusions END,
    CASE WHEN extras IS NULL OR extras IN ('', 'null') THEN NULL ELSE extras END,
    order_time
FROM customer_orders
ORDER BY order_id, pizza_id;

-- ------------------------------------------------------------
-- runner_orders_clean
-- - pickup_time: 'null' text -> real NULL, cast to DATETIME
-- - distance: strips 'km' suffix (with/without space), cast
--   to DECIMAL, renamed distance_km
-- - duration: strips 'minutes'/'mins'/'minute' suffixes, cast
--   to integer, renamed duration_mins
-- - cancellation: '', 'null', and real NULL all become NULL
-- ------------------------------------------------------------
DROP TABLE IF EXISTS runner_orders_clean;

CREATE TABLE runner_orders_clean (
    order_id      INT,
    runner_id     INT,
    pickup_time   DATETIME,
    distance_km   DECIMAL(5,1),
    duration_mins INT,
    cancellation  VARCHAR(30)
);

INSERT INTO runner_orders_clean (order_id, runner_id, pickup_time, distance_km, duration_mins, cancellation)
SELECT
    order_id,
    runner_id,
    CASE WHEN pickup_time = 'null' THEN NULL ELSE CAST(pickup_time AS DATETIME) END,
    CASE WHEN distance = 'null' THEN NULL
         ELSE CAST(TRIM(REPLACE(distance, 'km', '')) AS DECIMAL(5,1))
    END,
    CASE WHEN duration = 'null' THEN NULL
         ELSE CAST(
             TRIM(REPLACE(REPLACE(REPLACE(duration, 'minutes', ''), 'minute', ''), 'mins', ''))
             AS UNSIGNED)
    END,
    CASE WHEN cancellation IS NULL OR cancellation IN ('', 'null') THEN NULL ELSE cancellation END
FROM runner_orders;

-- ------------------------------------------------------------
-- pizza_recipes_clean
-- Splits each pizza's comma-separated standard topping list
-- into one row per (pizza_id, topping_id), via a recursive CTE.
-- ------------------------------------------------------------
DROP TABLE IF EXISTS pizza_recipes_clean;

CREATE TABLE pizza_recipes_clean (
    pizza_id   INT,
    topping_id INT
);

INSERT INTO pizza_recipes_clean (pizza_id, topping_id)
WITH RECURSIVE split AS (
    SELECT
        pizza_id,
        TRIM(SUBSTRING_INDEX(toppings, ',', 1)) AS topping_id,
        CASE WHEN LOCATE(',', toppings) = 0 THEN ''
             ELSE TRIM(SUBSTRING(toppings FROM LOCATE(',', toppings) + 1))
        END AS remainder
    FROM pizza_recipes

    UNION ALL

    SELECT
        pizza_id,
        TRIM(SUBSTRING_INDEX(remainder, ',', 1)),
        CASE WHEN LOCATE(',', remainder) = 0 THEN ''
             ELSE TRIM(SUBSTRING(remainder FROM LOCATE(',', remainder) + 1))
        END
    FROM split
    WHERE remainder <> ''
)
SELECT pizza_id, CAST(topping_id AS UNSIGNED)
FROM split;

-- ------------------------------------------------------------
-- customer_orders_exclusions_split / customer_orders_extras_split
-- Splits each pizza line item's exclusions/extras list into one
-- row per (row_id, topping_id), preserving original list order
-- in list_position (needed later to rebuild "Exclude X, Y"
-- strings in the same order the customer specified them).
-- ------------------------------------------------------------
DROP TABLE IF EXISTS customer_orders_exclusions_split;

CREATE TABLE customer_orders_exclusions_split (
    row_id        INT,
    list_position INT,
    topping_id    INT
);

INSERT INTO customer_orders_exclusions_split (row_id, list_position, topping_id)
WITH RECURSIVE split AS (
    SELECT
        row_id,
        1 AS list_position,
        TRIM(SUBSTRING_INDEX(exclusions, ',', 1)) AS topping_id,
        CASE WHEN LOCATE(',', exclusions) = 0 THEN ''
             ELSE TRIM(SUBSTRING(exclusions FROM LOCATE(',', exclusions) + 1))
        END AS remainder
    FROM customer_orders_clean
    WHERE exclusions IS NOT NULL

    UNION ALL

    SELECT
        row_id,
        list_position + 1,
        TRIM(SUBSTRING_INDEX(remainder, ',', 1)),
        CASE WHEN LOCATE(',', remainder) = 0 THEN ''
             ELSE TRIM(SUBSTRING(remainder FROM LOCATE(',', remainder) + 1))
        END
    FROM split
    WHERE remainder <> ''
)
SELECT row_id, list_position, CAST(topping_id AS UNSIGNED)
FROM split;

DROP TABLE IF EXISTS customer_orders_extras_split;

CREATE TABLE customer_orders_extras_split (
    row_id        INT,
    list_position INT,
    topping_id    INT
);

INSERT INTO customer_orders_extras_split (row_id, list_position, topping_id)
WITH RECURSIVE split AS (
    SELECT
        row_id,
        1 AS list_position,
        TRIM(SUBSTRING_INDEX(extras, ',', 1)) AS topping_id,
        CASE WHEN LOCATE(',', extras) = 0 THEN ''
             ELSE TRIM(SUBSTRING(extras FROM LOCATE(',', extras) + 1))
        END AS remainder
    FROM customer_orders_clean
    WHERE extras IS NOT NULL

    UNION ALL

    SELECT
        row_id,
        list_position + 1,
        TRIM(SUBSTRING_INDEX(remainder, ',', 1)),
        CASE WHEN LOCATE(',', remainder) = 0 THEN ''
             ELSE TRIM(SUBSTRING(remainder FROM LOCATE(',', remainder) + 1))
        END
    FROM split
    WHERE remainder <> ''
)
SELECT row_id, list_position, CAST(topping_id AS UNSIGNED)
FROM split;

-- ------------------------------------------------------------
-- Sanity checks
-- ------------------------------------------------------------
SELECT * FROM customer_orders_clean ORDER BY row_id;
SELECT * FROM runner_orders_clean ORDER BY order_id;
SELECT * FROM pizza_recipes_clean ORDER BY pizza_id, topping_id;
SELECT * FROM customer_orders_exclusions_split ORDER BY row_id, list_position;
SELECT * FROM customer_orders_extras_split ORDER BY row_id, list_position;
