USE restaurant_db;

SELECT * FROM menu_items;
SELECT * FROM order_details LIMIT 20;

-- 1. Explore the items table
-- View the menu_items table and write a query to find the number of items on the menu
SELECT COUNT(*) AS menu_size FROM menu_items;

-- What are the least and most expensive items on the menu?
SELECT 	item_name AS cheapest_dish
FROM 	menu_items
WHERE	price = (SELECT MIN(price) FROM menu_items);

SELECT 	item_name AS expensive_dish
FROM 	menu_items
WHERE	price = (SELECT MAX(price) FROM menu_items);

WITH cheap AS (
	SELECT 	item_name AS dish, price
	FROM 	menu_items
	WHERE	price = (SELECT MIN(price) FROM menu_items)
),
expensive AS (
	SELECT 	item_name AS dish, price
	FROM 	menu_items
	WHERE	price = (SELECT MAX(price) FROM menu_items)
)
SELECT 	c.dish AS cheapest_dish, c.price AS cheapest_price, e.dish AS expensive_dish, e.price AS expensive_price
FROM	cheap c, expensive e;

-- How many Italian dishes are on the menu? What are the least and most expensive Italian dishes on the menu?
SELECT 	COUNT(*)
FROM 	menu_items
WHERE	category = 'Italian';

SELECT 	item_name AS cheapest_dish
FROM 	menu_items
WHERE	price = (SELECT MIN(price) FROM menu_items WHERE category = 'Italian') AND category = 'Italian';

SELECT 	item_name AS expensive_dish
FROM 	menu_items
WHERE	price = (SELECT MAX(price) FROM menu_items WHERE category = 'Italian') AND category = 'Italian';

WITH cheap AS (
	SELECT 	item_name AS dish, price
	FROM 	menu_items
	WHERE	price = (SELECT MIN(price) FROM menu_items WHERE category = 'Italian') AND category = 'Italian'
),
expensive AS (
	SELECT 	item_name AS dish, price
	FROM 	menu_items
	WHERE	price = (SELECT MAX(price) FROM menu_items WHERE category = 'Italian') AND category = 'Italian'
)
SELECT 	c.dish AS cheapest_dish, c.price AS cheapest_price, e.dish AS expensive_dish, e.price AS expensive_price
FROM	cheap c, expensive e;

-- How many dishes are in each category? What is the average dish price within each category?
SELECT 	category, COUNT(*) AS count, ROUND(AVG(price), 2) AS average_price
FROM 	menu_items
GROUP BY category
ORDER BY category;

-- 2. Explore the orders table
-- View the order_details table. What is the date range of the table?
SELECT	MIN(order_date) AS min_date, MAX(order_date) AS max_date, DATEDIFF(MAX(order_date), MIN(order_date)) AS diff_days
FROM	order_details;

-- How many orders were made within this date range? How many items were ordered within this date range?
SELECT	COUNT(DISTINCT order_id) AS orders_count, COUNT(item_id) AS items_ordered
FROM	order_details;

-- Which orders had the most number of items?
SELECT	order_id, COUNT(item_id) AS items_count
FROM	order_details
GROUP BY order_id
ORDER BY COUNT(item_id) DESC;

-- How many orders had more than 12 items?
WITH orders_items AS (
	SELECT	order_id, COUNT(item_id) AS items_count
	FROM	order_details
	GROUP BY order_id
	HAVING 	items_count > 12
	ORDER BY COUNT(item_id) DESC
)
SELECT	COUNT(*) AS orders_above_12_items
FROM	orders_items;

-- 3. Analyze customer behavior
-- Combine the menu_items and order_details tables into a single table
SELECT 	*
FROM	order_details o
		JOIN menu_items m ON o.item_id = m.menu_item_id;

-- What were the least and most ordered items? What categories were they in?
SELECT 	m.item_name, m.category, COUNT(o.item_id) AS count
FROM	order_details o
	JOIN menu_items m ON o.item_id = m.menu_item_id
GROUP BY m.item_name, m.category
ORDER BY COUNT(o.item_id) DESC;

-- What were the top 5 orders that spent the most money?
SELECT 	o.order_id, o.order_date, SUM(m.price) AS total
FROM	order_details o
	JOIN menu_items m ON o.item_id = m.menu_item_id
GROUP BY o.order_id, o.order_date
ORDER BY SUM(m.price) DESC
LIMIT 5;

-- View the details of the highest spend order. Which specific items were purchased?
WITH highest_spend_order AS (
	SELECT 	o.order_id, SUM(m.price) AS total
	FROM	order_details o
		JOIN menu_items m ON o.item_id = m.menu_item_id
	GROUP BY o.order_id, o.order_date
	ORDER BY SUM(m.price) DESC
    LIMIT 1
),
hso_items AS (
	SELECT	m.item_name
	FROM	menu_items m
			JOIN order_details o ON o.item_id = m.menu_item_id
			JOIN highest_spend_order h ON o.order_id = h.order_id
)
SELECT	item_name, COUNT(*) AS dishes
FROM 	hso_items
GROUP BY item_name
ORDER BY item_name;
-- -----------------
WITH highest_spend_order AS (
	SELECT 	o.order_id, SUM(m.price) AS total
	FROM	order_details o
		JOIN menu_items m ON o.item_id = m.menu_item_id
	GROUP BY o.order_id, o.order_date
	ORDER BY SUM(m.price) DESC
    LIMIT 1
),
hso_items AS (
	SELECT	m.item_name, COUNT(*) AS dishes
	FROM	menu_items m
			JOIN order_details o ON o.item_id = m.menu_item_id
			JOIN highest_spend_order h ON o.order_id = h.order_id
	GROUP BY item_name
	ORDER BY item_name
)
SELECT * FROM hso_items;

-- BONUS: View the details of the top 5 highest spend orders
WITH item_count AS (
	SELECT 	o.order_id, o.order_date, CONCAT(m.item_name, ' (', COUNT(*), ')') AS item 
	FROM 	menu_items m
			JOIN order_details o ON m.menu_item_id = o.item_id
    GROUP BY o.order_id, o.order_date, m.item_name
    ORDER BY o.order_id
),
items_concat AS (
	SELECT	order_id, order_date, GROUP_CONCAT(DISTINCT item ORDER BY item  SEPARATOR ', ') AS items
    FROM	item_count
    GROUP BY order_id, order_date
),
order_total AS (
	SELECT 	o.order_id, SUM(m.price) AS total
	FROM	order_details o
		JOIN menu_items m ON o.item_id = m.menu_item_id
	GROUP BY o.order_id, o.order_date
)
SELECT 	o.*, i.items
FROM	order_total o
		JOIN items_concat i ON o.order_id = i.order_id
ORDER BY o.total DESC
LIMIT 5;

/* 4. Final Project Question
How much was the most expensive order in the dataset? */
# 192.15
SELECT 	o.order_id, SUM(m.price) AS total
FROM	order_details o
	JOIN menu_items m ON o.item_id = m.menu_item_id
GROUP BY o.order_id
ORDER BY SUM(m.price) DESC
LIMIT 1;
