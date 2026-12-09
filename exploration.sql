SELECT COUNT(*) FROM product_properties;
-- 1534050 (1.53million) rows

SELECT COUNT(*) FROM add_to_cart;
--  7541117 (7.54 million) rows

SELECT COUNT(*) FROM product_buy;
-- 2318502 (2.32 million)

SELECT COUNT(*) FROM remove_from_cart;
--  2688894 (2.69 million) rows

SELECT COUNT(*) FROM page_visit;
-- 199451980 (199.45 million) rows

SELECT COUNT(*) FROM search_query;
--  13223769 (13.22 million) rows


-- Exploring product_buy table:
--- How many purchase events did each user generate? 
SELECT client_id, COUNT(*) AS total_purchases_events
FROM product_buy
GROUP BY client_id
ORDER BY total_purchases_events DESC;
--- Max purchase events per user: 644
--- Min purchase events per observed buyer: 1


-- Exploring page_visit table:
--- I want to know: how many page visit events did each user generate? 
SELECT client_id, COUNT(*) AS total_page_visits
FROM page_visit
GROUP BY client_id
ORDER BY total_page_visits DESC; 
--- Max page visit events per user: 55 561
--- Min page visit events per observed visitor: 1
--- Page visit events do not represent distinct browsing sessions
--- Extremely high activity may warrant further investigation

-- Calculating the median:
WITH user_page_visits AS (
    SELECT client_id, COUNT(*) AS total_page_visits
    FROM page_visit
    GROUP BY client_id
)
SELECT MEDIAN(total_page_visits) AS median_page_visits_per_user
FROM user_page_visits; 
--- Median visits events per user observed = 2


-- Calculating average/mean: 
WITH user_page_visits AS (
    SELECT client_id, COUNT (*) AS total_page_visits 
    FROM page_visit 
    GROUP BY client_id
)
SELECT AVG(total_page_visits) AS average_page_visits_per_user
FROM user_page_visits; 
--- Mean page visit events per observed user: 9.07


-- Calculating 25th percentile (q1) and 75th percentile (q3)
WITH user_page_visits AS (
    SELECT client_id, COUNT (*) AS total_page_visits
    FROM page_visit
    GROUP BY client_id
)
SELECT 
    QUANTILE(total_page_visits, 0.25) AS Q1_25thPercentile,
    QUANTILE(total_page_visits ,0.75) AS Q3_75thPercentile
FROM user_page_visits;
--- Q1 = 1 and Q3 = 6


-- Observed users: 21 993 998
-- Min: 1
-- Q1: 1
-- Median: 2
-- Q3: 6
-- Mean: 9.07
-- Max: 55 561


--  Calculating IQR and upper bound: 
WITH user_page_visits AS (
    SELECT client_id, COUNT (*) AS total_page_visits
    FROM page_visit
    GROUP BY client_id
),
q1_and_q3 AS (
    SELECT QUANTILE(total_page_visits, 0.25) AS Q1, 
    QUANTILE(total_page_visits ,0.75) AS Q3
    FROM user_page_visits
)

SELECT Q3 - Q1 AS iqr, 
Q3 + 1.5 * (Q3 - Q1) AS upper_bound
FROM q1_and_q3;
--- IQR = 5
--- Upper Bound = 13,5 


-- Identifying potential outliers using the IQR method:
WITH user_page_visits AS (
    SELECT client_id, COUNT (*) AS total_page_visits
    FROM page_visit
    GROUP BY client_id
),
q1_and_q3 AS (
    SELECT QUANTILE(total_page_visits, 0.25) AS Q1, 
    QUANTILE(total_page_visits ,0.75) AS Q3
    FROM user_page_visits
),
iqr_and_upperbound AS (
    SELECT Q3 - Q1 AS iqr, 
    Q3 + 1.5 * (Q3 - Q1) AS upper_bound
    FROM q1_and_q3
)
SELECT total_page_visits, upper_bound
FROM user_page_visits
CROSS JOIN iqr_and_upperbound
WHERE total_page_visits > upper_bound;
--- Users above the upper bound: 2 825 075
--- Users with 14 or more page visit events are flagged as potential outliers
--- Being a statistical outlier does not necessarily mean that the user is behaving unusually.

-- Calculating the percentage of users above the upper bound
WITH user_page_visits AS (
    SELECT client_id, COUNT (*) AS total_page_visits
    FROM page_visit
    GROUP BY client_id
),
q1_and_q3 AS (
    SELECT QUANTILE(total_page_visits, 0.25) AS Q1, 
    QUANTILE(total_page_visits ,0.75) AS Q3
    FROM user_page_visits
),
iqr_and_upperbound AS (
    SELECT Q3 - Q1 AS iqr, 
    Q3 + 1.5 * (Q3 - Q1) AS upper_bound
    FROM q1_and_q3
)
SELECT 
    COUNT(*) as total_users,
    COUNT(*) FILTER (WHERE total_page_visits > upper_bound) AS user_above_upperbound
FROM user_page_visits 
CROSS JOIN iqr_and_upperbound;


WITH user_page_visits AS (
    SELECT client_id, COUNT (*) AS total_page_visits
    FROM page_visit
    GROUP BY client_id
),
q1_and_q3 AS (
    SELECT QUANTILE(total_page_visits, 0.25) AS Q1, 
    QUANTILE(total_page_visits ,0.75) AS Q3
    FROM user_page_visits
),
iqr_and_upperbound AS (
    SELECT Q3 - Q1 AS iqr, 
    Q3 + 1.5 * (Q3 - Q1) AS upper_bound
    FROM q1_and_q3
)
SELECT 
    COUNT(*) as total_users,
    COUNT(*) FILTER (WHERE total_page_visits > upper_bound) AS user_above_upperbound,
    ((user_above_upperbound / total_users) * 100) AS percentage_upperbound,
FROM user_page_visits 
CROSS JOIN iqr_and_upperbound;
-- Percentage of users above upper bound = 12,8% 