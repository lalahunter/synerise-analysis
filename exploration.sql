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


-- Calculating 90th, 95th, 99th and 99.9th percentiles (p90, p95, p99, p99.9) 
WITH user_page_visits AS (
    SELECT client_id, COUNT(*) AS total_page_visits
    FROM page_visit
    GROUP BY client_id
)
SELECT 
    QUANTILE (total_page_visits, 0.90) AS p90,
    QUANTILE (total_page_visits, 0.95) AS p95,
    QUANTILE (total_page_visits, 0.99) AS p99,
    QUANTILE (total_page_visits, 0.999) AS p99_9
FROM user_page_visits;
--- p90 = 17
--- p95 = 33
--- p99 = 110
--- p99_9 = 442


--- Calculation of number of users per segmentation via quantiles
WITH user_page_visits AS (
    SELECT client_id, COUNT(*) AS total_page_visits
    FROM page_visit
    GROUP BY client_id
),
quantiles_segments AS (
    SELECT 
        QUANTILE(total_page_visits, 0.50) AS p50,
        QUANTILE(total_page_visits ,0.75) AS p75,
        QUANTILE(total_page_visits, 0.90) AS p90,
        QUANTILE(total_page_visits, 0.95) AS p95,
        QUANTILE(total_page_visits, 0.99) AS p99,
        QUANTILE(total_page_visits, 0.999) AS p99_9
    FROM user_page_visits
)
SELECT 
    COUNT(*) FILTER (
        WHERE total_page_visits <= p50
    ) AS up_p50_segment,
    COUNT(*) FILTER (
        WHERE total_page_visits > p50
        AND total_page_visits <= p75
    ) AS p50_p75_segment,
    COUNT(*) FILTER (
        WHERE total_page_visits > p75 
        AND total_page_visits <= p90
    ) AS p75_p90_segment,
    COUNT(*) FILTER (
        WHERE total_page_visits > p90
        AND total_page_visits <= p95
    ) AS p90_p95_segment,
    COUNT(*) FILTER (
        WHERE total_page_visits > p95
         AND total_page_visits <= p99
    ) AS p95_p99_segment,
    COUNT(*) FILTER (
        WHERE total_page_visits > p99
        AND total_page_visits <= p99_9
    ) AS p99_p99_9_segment,
    COUNT(*) FILTER (
        WHERE total_page_visits > p99_9
    ) AS above_p99_9_segment
FROM user_page_visits
CROSS JOIN quantiles_segments; 
--- Up 50% = 11 731 499 users
--- 50% to 75% = 4 961 437 users
--- 75 to 90% = 3 111 110 users
--- 90 to 95% = 1 115 926 users
--- 95 to 99% = 854 802 users
--- 99 to 99,9% = 197 246 users
--- above 99,9% = 21 978 users


-- Calculating the percentage of users in each segment:
WITH user_page_visits AS (
    SELECT client_id, COUNT (*) AS total_page_visits
    FROM page_visit
    GROUP BY client_id
),
quantiles_segments AS (
    SELECT 
        QUANTILE(total_page_visits, 0.50) AS p50,
        QUANTILE(total_page_visits ,0.75) AS p75,
        QUANTILE(total_page_visits, 0.90) AS p90,
        QUANTILE(total_page_visits, 0.95) AS p95,
        QUANTILE(total_page_visits, 0.99) AS p99,
        QUANTILE(total_page_visits, 0.999) AS p99_9
    FROM user_page_visits
),
percentages_segments AS (
    SELECT 
        COUNT (*) AS total_users,
        COUNT(*) FILTER (
        WHERE total_page_visits <= p50) AS up_p50_segment,
        COUNT(*) FILTER (
        WHERE total_page_visits > p50
        AND total_page_visits <= p75) AS p50_p75_segment,
        COUNT(*) FILTER (
        WHERE total_page_visits > p75 
        AND total_page_visits <= p90) AS p75_p90_segment,
        COUNT(*) FILTER (
        WHERE total_page_visits > p90
        AND total_page_visits <= p95) AS p90_p95_segment,
        COUNT(*) FILTER (
        WHERE total_page_visits > p95
        AND total_page_visits <= p99) AS p95_p99_segment,
        COUNT(*) FILTER (
        WHERE total_page_visits > p99
        AND total_page_visits <= p99_9) AS p99_p99_9_segment,
        COUNT(*) FILTER (
        WHERE total_page_visits > p99_9) AS above_p99_9_segment
    FROM user_page_visits
    CROSS JOIN quantiles_segments
)
SELECT 
    (up_p50_segment / total_users) * 100 AS percentage_up50,
    (p50_p75_segment / total_users) * 100 AS percentage_p50_p75,
    (p75_p90_segment / total_users) * 100 AS percentage_p75_p90,
    (p90_p95_segment / total_users) * 100 AS percentage_p90_p95,
    (p95_p99_segment / total_users) * 100 AS percentage_p95_p99,
    (p99_p99_9_segment / total_users) * 100 AS percentage_p99_p99_9,
    (above_p99_9_segment / total_users) * 100 AS percentage_abovep99_9
FROM percentages_segments; 
--- % up 50% = 53.33% of users
--- 50% to 75% = 22.56% of users 
--- 75 to 90% = 14.14% of users
--- 90 to 95% = 5.07% of users
--- 95 to 99% = 3.89% of users
--- 99 to 99,9% = 0.90% of users
--- above 99,9% = 0.099% of users


-- Counting distinct users with at least one purchase event
SELECT COUNT(DISTINCT client_id) AS distinct_clients
FROM product_buy;
--- 909 210 distinct users in product_buy


-- Identifying users with both page visits and purchase events
WITH user_page_visits AS (
    SELECT client_id, COUNT(*) AS total_page_visits
    FROM page_visit
    GROUP BY client_id
),
user_product_buy AS (
    SELECT client_id, COUNT(*) AS total_product_buy
    FROM product_buy
    GROUP BY client_id
)
SELECT * 
FROM user_page_visits upv 
JOIN user_product_buy upb
ON upv.client_id = upb.client_id;
--- 640 340 rows
--- for example client '9953173' registered:
---- 17 page visits, 3 product buy EVENTS (not necessarily 3 distincts products)
---- belongs to the P75–P90 (7–17 events) segment (=14,15% of users)


-- Identifying users with both page visit and purchase events using INNER JOIN
WITH user_page_visits AS (
    SELECT client_id, COUNT(*) AS total_page_visits
    FROM page_visit
    GROUP BY client_id
),
user_product_buy AS (
    SELECT client_id, COUNT(*) AS total_product_buy
    FROM product_buy
    GROUP BY client_id
)
SELECT * 
FROM user_page_visits upv 
JOIN user_product_buy upb
ON upv.client_id = upb.client_id;
--- 640,340 users with both page visit and purchase events


-- Combining browsing and purchase activity using LEFT JOIN to retain all observed visitors
WITH user_page_visits AS (
    SELECT client_id, COUNT(*) AS total_page_visits
    FROM page_visit
    GROUP BY client_id
),
user_product_buy AS (
    SELECT client_id, COUNT(*) AS total_product_buy
    FROM product_buy
    GROUP BY client_id
)
SELECT * 
FROM user_page_visits upv 
LEFT JOIN user_product_buy upb
ON upv.client_id = upb.client_id;
--- 21,993,998 users with recorded page visits, regardless of purchase activity


-- Calculating the percentage of buyers within each browsing activity segment
WITH user_page_visits AS (
    SELECT client_id, COUNT(*) AS total_page_visits
    FROM page_visit
    GROUP BY client_id
),
user_product_buy AS (
    SELECT client_id, COUNT(*) AS total_product_buy
    FROM product_buy
    GROUP BY client_id
),
quantiles_segments AS (
    SELECT 
        QUANTILE(total_page_visits, 0.50) AS p50,
        QUANTILE(total_page_visits ,0.75) AS p75,
        QUANTILE(total_page_visits, 0.90) AS p90,
        QUANTILE(total_page_visits, 0.95) AS p95,
        QUANTILE(total_page_visits, 0.99) AS p99,
        QUANTILE(total_page_visits, 0.999) AS p99_9
    FROM user_page_visits
),
percentages_segments AS (
    SELECT 
        COUNT(*) FILTER (
        WHERE total_page_visits <= p50
        AND total_product_buy >= 1) AS up_p50_segment,
        COUNT(*) FILTER (WHERE total_page_visits <= p50) AS total_users_up_p50,

        COUNT(*) FILTER (
        WHERE total_page_visits > p50
        AND total_page_visits <= p75
        AND total_product_buy >= 1) AS p50_p75_segment,
        COUNT(*) FILTER (
        WHERE total_page_visits > p50
        AND total_page_visits <= p75) AS total_users_p50_p75_segment,
        
        COUNT(*) FILTER (
        WHERE total_page_visits > p75 
        AND total_page_visits <= p90
        AND total_product_buy >= 1) AS p75_p90_segment,
        COUNT(*) FILTER (
        WHERE total_page_visits > p75 
        AND total_page_visits <= p90) AS total_users_p75_p90_segment,

        COUNT(*) FILTER (
        WHERE total_page_visits > p90
        AND total_page_visits <= p95
        AND total_product_buy >= 1) AS p90_p95_segment,
        COUNT(*) FILTER (
        WHERE total_page_visits > p90
        AND total_page_visits <= p95) AS total_users_p90_p95_segment,

        COUNT(*) FILTER (
        WHERE total_page_visits > p95
        AND total_page_visits <= p99
        AND total_product_buy >= 1) AS p95_p99_segment,
        COUNT(*) FILTER (
        WHERE total_page_visits > p95
        AND total_page_visits <= p99) AS total_users_p95_p99_segment,

        COUNT(*) FILTER (
        WHERE total_page_visits > p99
        AND total_page_visits <= p99_9
        AND total_product_buy >= 1) AS p99_p99_9_segment,
        COUNT(*) FILTER (
        WHERE total_page_visits > p99
        AND total_page_visits <= p99_9) AS total_users_p99_p99_9_segment,

        COUNT(*) FILTER (
        WHERE total_page_visits > p99_9
        AND total_product_buy >= 1) AS above_p99_9_segment,
        COUNT(*) FILTER (WHERE total_page_visits > p99_9) AS total_users_above_p99_9_segment
    FROM user_page_visits upv
    LEFT JOIN user_product_buy upb
    ON upv.client_id = upb.client_id
    CROSS JOIN quantiles_segments
)
SELECT 
    (up_p50_segment / total_users_up_p50) * 100 AS buyers_up50,
    (p50_p75_segment / total_users_p50_p75_segment) * 100 AS buyers_p50_p75,
    (p75_p90_segment / total_users_p75_p90_segment) * 100 AS buyers_p75_p90,
    (p90_p95_segment / total_users_p90_p95_segment) * 100 AS buyers_p90_p95,
    (p95_p99_segment / total_users_p95_p99_segment) * 100 AS buyers_p95_p99,
    (p99_p99_9_segment / total_users_p99_p99_9_segment) * 100 AS buyers_p99_p99_9,
    (above_p99_9_segment / total_users_above_p99_9_segment) * 100 AS buyers_abovep99_9
FROM percentages_segments; 
--- buyers_up50: 0.11% 
--- buyers_p50_p75: 0.75%
--- buyers_p75_p90: 4.50%
--- buyers_p90_p95: 11.87%
--- buyers_p95_p99: 24.25%
--- buyers_p99_p99_9: 48.26%
--- buyers_abovep99_9: 67.46%

-- Summarizing browsing and purchasing activity by segment
WITH user_page_visits AS (
    SELECT client_id, COUNT(*) AS total_page_visits
    FROM page_visit
    GROUP BY client_id
),
user_product_buy AS (
    SELECT client_id, COUNT(*) AS total_product_buy
    FROM product_buy
    GROUP BY client_id
),
quantiles_segments AS (
    SELECT
        QUANTILE(total_page_visits, 0.50) AS p50,
        QUANTILE(total_page_visits, 0.75) AS p75,
        QUANTILE(total_page_visits, 0.90) AS p90,
        QUANTILE(total_page_visits, 0.95) AS p95,
        QUANTILE(total_page_visits, 0.99) AS p99,
        QUANTILE(total_page_visits, 0.999) AS p99_9
    FROM user_page_visits
),
segmented_users AS (
    SELECT
        upv.client_id,
        total_page_visits,
        total_product_buy,
        CASE
            WHEN total_page_visits <= p50 THEN 'Up to P50'
            WHEN total_page_visits <= p75 THEN 'P50-P75'
            WHEN total_page_visits <= p90 THEN 'P75-P90'
            WHEN total_page_visits <= p95 THEN 'P90-P95'
            WHEN total_page_visits <= p99 THEN 'P95-P99'
            WHEN total_page_visits <= p99_9 THEN 'P99-P99.9'
            ELSE 'Above P99.9'
        END AS segment
    FROM user_page_visits upv
    LEFT JOIN user_product_buy upb
    ON upv.client_id = upb.client_id
    CROSS JOIN quantiles_segments
)
SELECT
    segment,
    COUNT(*) AS total_users,
    COUNT(*) FILTER (WHERE total_product_buy >= 1) AS buyers,
    (buyers / total_users) * 100 AS percentage_buyers,
    SUM(total_product_buy) AS total_purchase_events,
    (total_purchase_events / SUM(SUM(total_product_buy)) OVER ()) * 100 AS percentage_purchase_events
FROM segmented_users
GROUP BY segment
ORDER BY MIN(total_page_visits);



-- Calculating the total number of purchase events per browsing activity segment
WITH user_page_visits AS (
    SELECT client_id, COUNT(*) AS total_page_visits
    FROM page_visit
    GROUP BY client_id
),
user_product_buy AS (
    SELECT client_id, COUNT(*) AS total_product_buy
    FROM product_buy
    GROUP BY client_id
),
quantiles_segments AS (
    SELECT 
        QUANTILE(total_page_visits, 0.50) AS p50,
        QUANTILE(total_page_visits ,0.75) AS p75,
        QUANTILE(total_page_visits, 0.90) AS p90,
        QUANTILE(total_page_visits, 0.95) AS p95,
        QUANTILE(total_page_visits, 0.99) AS p99,
        QUANTILE(total_page_visits, 0.999) AS p99_9
    FROM user_page_visits
),
purchase_events_per_segment AS (
    SELECT 
        SUM(total_product_buy) FILTER (
        WHERE total_page_visits <= p50) AS purchase_events_up_p50,
        SUM(total_product_buy) FILTER (
        WHERE total_page_visits > p50
        AND total_page_visits <= p75) AS purchase_events_p50_p75,
        SUM(total_product_buy) FILTER (
        WHERE total_page_visits > p75 
        AND total_page_visits <= p90) AS purchase_events_p75_p90,
        SUM(total_product_buy) FILTER (
        WHERE total_page_visits > p90
        AND total_page_visits <= p95) AS purchase_events_p90_p95,
        SUM(total_product_buy) FILTER (
        WHERE total_page_visits > p95
        AND total_page_visits <= p99) AS purchase_events_p95_p99,
        SUM(total_product_buy) FILTER (
        WHERE total_page_visits > p99
        AND total_page_visits <= p99_9) AS purchase_events_p99_p99_9,
        SUM(total_product_buy) FILTER (
        WHERE total_page_visits > p99_9) AS purchase_events_above_p99_9,
    FROM user_page_visits upv        
    LEFT JOIN user_product_buy upb
    ON upv.client_id = upb.client_id
    CROSS JOIN quantiles_segments
)
SELECT *
FROM purchase_events_per_segment;
--- Up to p50: 19,821 purchase events
--- p50-p75: 55,505 purchase events
--- p75-p90: 213,880 purchase events
--- p90-p95: 241,331 purchase events
--- p95-p99: 550,967 purchase events
--- p99-p99.9: 511,888 purchase events
--- Above p99.9: 228,197 purchase events