SELECT * FROM customers;
SELECT * FROM transactions;

#1
WITH monthly_data AS (
    SELECT 
        ID_client,
        DATE_FORMAT(date_new, '%Y-%m') AS month,
        COUNT(ID_check) AS operations_count,
        SUM(SUM_payment) AS monthly_amount,
        AVG(SUM_payment) AS avg_check
    FROM transactions
    WHERE date_new >= '2015-06-01'
      AND date_new < '2016-06-01'
    GROUP BY 
        ID_client,
        DATE_FORMAT(date_new, '%Y-%m')
),

regular_clients AS (
    SELECT ID_client
    FROM monthly_data
    GROUP BY ID_client
    HAVING COUNT(DISTINCT month) = 12
)

    SELECT 
        m.ID_client,
        ROUND(SUM(m.monthly_amount) / SUM(m.operations_count), 2)
            AS avg_check_period,
        ROUND(AVG(m.monthly_amount), 2)
            AS avg_monthly_amount,
        SUM(m.operations_count) AS total_operations
    FROM monthly_data m
    JOIN regular_clients r
        ON m.ID_client = r.ID_client
    GROUP BY m.ID_client;



#2
WITH gender_data AS (
    SELECT
        DATE_FORMAT(t.date_new, '%Y-%m') AS month,
       CASE
            WHEN c.Gender = 'M' THEN 'M'
            WHEN c.Gender = 'F' THEN 'F'
            ELSE 'NA'
        END AS gender,
          COUNT(DISTINCT t.ID_client) AS clients_count,
          SUM(t.SUM_payment) AS total_amount
    FROM transactions t
	LEFT JOIN customers c ON t.ID_client = c.ID_client
    WHERE t.date_new >= '2015-06-01' AND t.date_new < '2016-06-01'
    GROUP BY DATE_FORMAT(t.date_new, '%Y-%m'),
        CASE
            WHEN c.Gender = 'M' THEN 'M'
            WHEN c.Gender = 'F' THEN 'F'
            ELSE 'NA'
		END
),
monthly_totals AS (
    SELECT
        month,
        SUM(clients_count) AS total_clients,
        SUM(total_amount) AS monthly_amount
    FROM gender_data
    GROUP BY month
)
SELECT
    g.month,
    g.gender,
    g.clients_count,
	ROUND(g.clients_count * 100.0 / m.total_clients, 2) AS gender_percent,
    ROUND(g.total_amount, 2) AS total_amount,
    ROUND(g.total_amount * 100.0 / m.monthly_amount, 2) AS spending_share
FROM gender_data g
JOIN monthly_totals m ON g.month = m.month
ORDER BY g.month, g.gender;


#3
WITH age_data AS (
    SELECT
        ID_client,
        CASE
            WHEN AGE BETWEEN 0 AND 9 THEN '0-9'
            WHEN AGE BETWEEN 10 AND 19 THEN '10-19'
            WHEN AGE BETWEEN 20 AND 29 THEN '20-29'
            WHEN AGE BETWEEN 30 AND 39 THEN '30-39'
            WHEN AGE BETWEEN 40 AND 49 THEN '40-49'
            WHEN AGE BETWEEN 50 AND 59 THEN '50-59'
            WHEN AGE BETWEEN 60 AND 69 THEN '60-69'
            WHEN AGE BETWEEN 70 AND 79 THEN '70-79'
            ELSE 'NA'
        END AS age_group
    FROM Customers
),
quarterly_data AS (
    SELECT
        a.age_group,
        YEAR(t.date_new) AS year,
        QUARTER(t.date_new) AS quarter,
        COUNT(t.ID_check) AS operations_count,
        COUNT(DISTINCT t.ID_client) AS clients_count,
        SUM(t.SUM_payment) AS total_amount,
        AVG(t.SUM_payment) AS avg_check
    FROM transactions t
    LEFT JOIN age_data a
        ON t.ID_client = a.ID_client
    WHERE t.date_new >= '2015-06-01'
      AND t.date_new < '2016-06-01'
    GROUP BY
        a.age_group,
        YEAR(t.date_new),
        QUARTER(t.date_new)
),
yearly_data AS (
    SELECT
        age_group,
        SUM(operations_count) AS total_operations_year,
        SUM(total_amount) AS total_sum_year
    FROM quarterly_data
    GROUP BY age_group
)
SELECT
    qs.age_group,
    qs.operations_count AS quarterly_operations,
    qs.total_amount AS quarterly_sum,
    ROUND(qs.avg_check, 2) AS avg_sum_per_operation,
    qs.clients_count AS clients_per_quarter,
    ROUND(qs.operations_count * 100.0 / ast.total_operations_year, 2) 
        AS operation_share_quarter,
    ROUND(qs.total_amount * 100.0 / ast.total_sum_year, 2) AS sum_share_quarter
FROM quarterly_data qs
JOIN yearly_data ast ON qs.age_group = ast.age_group
ORDER BY qs.age_group, qs.year, qs.quarter;
