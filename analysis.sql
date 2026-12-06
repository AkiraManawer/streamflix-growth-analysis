-- ============================================
-- StreamFlix Growth Analysis
-- Project 2
-- ============================================

-- SECTION A: DATES AND TIME

-- Q1
SELECT
    strftime('%Y-%m', signup_date) AS month,
    COUNT(*) AS signups
FROM users
GROUP BY month
ORDER BY month;

-- Q2
SELECT
    strftime('%Y-%m', pay_date) AS month,
    SUM(amount) AS revenue
FROM payments
GROUP BY month
ORDER BY month;

-- Q3
SELECT
    full_name,
    CAST(julianday(cancel_date) - julianday(signup_date) AS INTEGER) AS days_stayed
FROM users
WHERE cancel_date IS NOT NULL
ORDER BY days_stayed DESC;

-- Q4
SELECT
    plan,
    ROUND(AVG(age), 1) AS average_age
FROM users
GROUP BY plan
ORDER BY plan;

-- Section B: CTE

-- Q5
WITH watch_time AS (
    SELECT
        user_id,
        SUM(minutes_watched) AS total_minutes
    FROM views
    GROUP BY user_id
)
SELECT
    u.full_name,
    w.total_minutes
FROM watch_time w
JOIN users u
    ON w.user_id = u.user_id
WHERE w.total_minutes > (
    SELECT AVG(total_minutes)
    FROM watch_time
)
ORDER BY w.total_minutes DESC;

-- Q6
WITH plan_revenue AS (
    SELECT
        u.plan,
        SUM(p.amount) AS total_revenue
    FROM payments p
    JOIN users u
        ON p.user_id = u.user_id
    GROUP BY u.plan
)
SELECT
    plan,
    total_revenue,
    ROUND(
        100.0 * total_revenue /
        (SELECT SUM(total_revenue) FROM plan_revenue),
        2
    ) AS revenue_percentage
FROM plan_revenue
ORDER BY total_revenue DESC;

-- Q7
WITH plays_per_show AS (
    SELECT
        s.show_id,
        s.title,
        COUNT(v.view_id) AS plays
    FROM shows s
    JOIN views v
        ON s.show_id = v.show_id
    GROUP BY s.show_id, s.title
)
SELECT
    title,
    plays
FROM plays_per_show
WHERE plays > (
    SELECT AVG(plays)
    FROM plays_per_show
)
ORDER BY plays DESC;

-- Q8
WITH watch_time AS (
    SELECT
        u.user_id,
        u.full_name,
        UPPER(TRIM(u.country)) AS country,
        SUM(v.minutes_watched) AS total_minutes
    FROM users u
    JOIN views v
        ON u.user_id = v.user_id
    GROUP BY
        u.user_id,
        u.full_name,
        UPPER(TRIM(u.country))
),
ranked_users AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY country
            ORDER BY total_minutes DESC
        ) AS rn
    FROM watch_time
)
SELECT
    country,
    full_name,
    total_minutes
FROM ranked_users
WHERE rn = 1
ORDER BY country;

-- Section C

-- Q9`
WITH show_plays AS (
    SELECT
        s.show_id,
        s.title,
        COUNT(v.view_id) AS plays
    FROM shows s
    LEFT JOIN views v
        ON s.show_id = v.show_id
    GROUP BY s.show_id, s.title
)
SELECT
    title,
    plays,
    RANK() OVER (
        ORDER BY plays DESC
    ) AS ranking
FROM show_plays
ORDER BY ranking, title;

-- Q10
WITH genre_ranking AS (
    SELECT
        s.genre,
        s.title,
        COUNT(v.view_id) AS plays,
        ROW_NUMBER() OVER (
            PARTITION BY s.genre
            ORDER BY COUNT(v.view_id) DESC, s.title
        ) AS rn
    FROM shows s
    JOIN views v
        ON s.show_id = v.show_id
    GROUP BY s.show_id, s.genre, s.title
)
SELECT
    genre,
    title,
    plays
FROM genre_ranking
WHERE rn = 1
ORDER BY genre;

-- Q11
WITH user_watch AS (
    SELECT
        u.user_id,
        u.full_name,
        u.plan,
        COALESCE(SUM(v.minutes_watched), 0) AS total_minutes
    FROM users u
    LEFT JOIN views v
        ON u.user_id = v.user_id
    GROUP BY
        u.user_id,
        u.full_name,
        u.plan
)
SELECT
    plan,
    full_name,
    total_minutes,
    RANK() OVER (
        PARTITION BY plan
        ORDER BY total_minutes DESC
    ) AS ranking
FROM user_watch
ORDER BY plan, ranking, full_name;

-- Q12
WITH show_plays AS (
    SELECT
        s.show_id,
        s.title,
        COUNT(v.view_id) AS plays
    FROM shows s
    LEFT JOIN views v
        ON s.show_id = v.show_id
    GROUP BY s.show_id, s.title
)
SELECT
    title,
    plays,
    ROUND(
        100.0 * plays / SUM(plays) OVER (),
        2
    ) AS percentage_of_plays
FROM show_plays
ORDER BY plays DESC;

-- q13
WITH user_watch AS (
    SELECT
        u.user_id,
        u.full_name,
        COALESCE(SUM(v.minutes_watched), 0) AS total_minutes
    FROM users u
    LEFT JOIN views v
        ON u.user_id = v.user_id
    GROUP BY u.user_id, u.full_name
)
SELECT
    full_name,
    total_minutes,
    NTILE(4) OVER (
        ORDER BY total_minutes DESC, user_id
    ) AS quartile
FROM user_watch
ORDER BY quartile, total_minutes DESC;