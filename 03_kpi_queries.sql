-- ============================================================
--  Sales Dashboard for Regional Performance
--  Script 03: Analytical Queries & KPI Measures
--  These queries power each Power BI visual / DAX measure
-- ============================================================

USE sales_regional_db;

-- ──────────────────────────────────────────────────────────
--  KPI 1 │ Total Net Revenue (Overall)
-- ──────────────────────────────────────────────────────────
SELECT
    ROUND(SUM(net_revenue), 2)          AS total_net_revenue,
    ROUND(SUM(gross_revenue), 2)        AS total_gross_revenue,
    ROUND(SUM(discount_amount), 2)      AS total_discounts_given,
    COUNT(DISTINCT order_id)            AS total_orders,
    SUM(quantity)                       AS total_units_sold
FROM fact_sales
WHERE sale_date BETWEEN '2025-04-01' AND '2026-03-31';


-- ──────────────────────────────────────────────────────────
--  KPI 2 │ Revenue by Region — with Target vs Actual
-- ──────────────────────────────────────────────────────────
SELECT
    r.region_name,
    r.sales_manager,
    r.target_revenue,
    ROUND(SUM(fs.net_revenue), 2)           AS actual_revenue,
    ROUND(SUM(fs.net_revenue)
          - r.target_revenue, 2)            AS revenue_gap,
    ROUND(
        SUM(fs.net_revenue) / r.target_revenue * 100, 1
    )                                       AS achievement_pct,
    COUNT(DISTINCT fs.order_id)             AS total_orders
FROM fact_sales   fs
JOIN dim_region    r  ON fs.region_id = r.region_id
WHERE fs.sale_date BETWEEN '2025-04-01' AND '2026-03-31'
GROUP BY r.region_id, r.region_name, r.sales_manager, r.target_revenue
ORDER BY actual_revenue DESC;


-- ──────────────────────────────────────────────────────────
--  KPI 3 │ Monthly Sales Trend by Region (12 months)
-- ──────────────────────────────────────────────────────────
SELECT
    DATE_FORMAT(fs.sale_date, '%Y-%m')      AS sale_month,
    r.region_name,
    ROUND(SUM(fs.net_revenue), 2)           AS monthly_revenue,
    SUM(fs.quantity)                        AS units_sold,
    COUNT(DISTINCT fs.order_id)             AS orders
FROM fact_sales   fs
JOIN dim_region    r  ON fs.region_id  = r.region_id
WHERE fs.sale_date BETWEEN '2025-04-01' AND '2026-03-31'
GROUP BY DATE_FORMAT(fs.sale_date, '%Y-%m'), r.region_id, r.region_name
ORDER BY sale_month, r.region_name;


-- ──────────────────────────────────────────────────────────
--  KPI 4 │ Post-Festival Sales Drop Detection — South Region
--         Festival Period: Oct+Nov 2025  │  Post: Dec 2025
-- ──────────────────────────────────────────────────────────
WITH monthly_south AS (
    SELECT
        DATE_FORMAT(fs.sale_date, '%Y-%m')  AS sale_month,
        ROUND(SUM(fs.net_revenue), 2)       AS revenue
    FROM fact_sales  fs
    JOIN dim_region   r ON fs.region_id = r.region_id
    WHERE r.region_name = 'South'
    GROUP BY DATE_FORMAT(fs.sale_date, '%Y-%m')
),
festival_avg AS (
    SELECT AVG(revenue) AS festival_avg_revenue
    FROM monthly_south
    WHERE sale_month IN ('2025-10', '2025-11')
),
post_festival AS (
    SELECT revenue AS dec_revenue
    FROM monthly_south
    WHERE sale_month = '2025-12'
)
SELECT
    ROUND(f.festival_avg_revenue, 2)        AS festival_avg_revenue,
    ROUND(p.dec_revenue, 2)                 AS post_festival_revenue,
    ROUND(
        (p.dec_revenue - f.festival_avg_revenue)
        / f.festival_avg_revenue * 100
    , 1)                                    AS pct_change,
    CASE
        WHEN p.dec_revenue < f.festival_avg_revenue * 0.90
        THEN '⚠️  Significant Drop Detected'
        ELSE '✅  Within Acceptable Range'
    END                                     AS insight
FROM festival_avg f, post_festival p;


-- ──────────────────────────────────────────────────────────
--  KPI 5 │ Product Category Performance
-- ──────────────────────────────────────────────────────────
SELECT
    p.category,
    ROUND(SUM(fs.net_revenue), 2)           AS category_revenue,
    SUM(fs.quantity)                        AS units_sold,
    ROUND(AVG(fs.discount_pct), 1)          AS avg_discount_pct,
    ROUND(
        SUM(fs.net_revenue) /
        (SELECT SUM(net_revenue) FROM fact_sales) * 100
    , 2)                                    AS revenue_share_pct
FROM fact_sales   fs
JOIN dim_product   p  ON fs.product_id = p.product_id
GROUP BY p.category
ORDER BY category_revenue DESC;


-- ──────────────────────────────────────────────────────────
--  KPI 6 │ Return Rate by Region & Category
-- ──────────────────────────────────────────────────────────
SELECT
    r.region_name,
    p.category,
    COUNT(*)                                AS total_transactions,
    SUM(fs.is_returned)                     AS returned_count,
    ROUND(
        SUM(fs.is_returned) * 100.0 / COUNT(*)
    , 2)                                    AS return_rate_pct,
    ROUND(
        SUM(CASE WHEN fs.is_returned = 1
                 THEN fs.net_revenue ELSE 0 END)
    , 2)                                    AS revenue_at_risk
FROM fact_sales   fs
JOIN dim_region    r  ON fs.region_id  = r.region_id
JOIN dim_product   p  ON fs.product_id = p.product_id
GROUP BY r.region_name, p.category
ORDER BY return_rate_pct DESC;


-- ──────────────────────────────────────────────────────────
--  KPI 7 │ Top 10 Products by Revenue
-- ──────────────────────────────────────────────────────────
SELECT
    p.product_name,
    p.category,
    p.brand,
    ROUND(SUM(fs.net_revenue), 2)           AS product_revenue,
    SUM(fs.quantity)                        AS units_sold,
    ROUND(
        (p.unit_price - p.unit_cost)
        / p.unit_price * 100
    , 1)                                    AS gross_margin_pct
FROM fact_sales   fs
JOIN dim_product   p  ON fs.product_id = p.product_id
GROUP BY p.product_id, p.product_name, p.category,
         p.brand, p.unit_price, p.unit_cost
ORDER BY product_revenue DESC
LIMIT 10;


-- ──────────────────────────────────────────────────────────
--  KPI 8 │ Sales Channel Mix
-- ──────────────────────────────────────────────────────────
SELECT
    fs.channel,
    ROUND(SUM(fs.net_revenue), 2)           AS channel_revenue,
    COUNT(DISTINCT fs.order_id)             AS orders,
    ROUND(AVG(fs.net_revenue / fs.quantity), 2) AS avg_order_value,
    ROUND(
        SUM(fs.net_revenue) /
        (SELECT SUM(net_revenue) FROM fact_sales) * 100
    , 1)                                    AS revenue_share_pct
FROM fact_sales fs
GROUP BY fs.channel
ORDER BY channel_revenue DESC;


-- ──────────────────────────────────────────────────────────
--  KPI 9 │ Quarter-over-Quarter Growth by Region
-- ──────────────────────────────────────────────────────────
WITH quarterly AS (
    SELECT
        r.region_name,
        CONCAT('Q', QUARTER(fs.sale_date),
               '-', YEAR(fs.sale_date))     AS quarter_label,
        QUARTER(fs.sale_date)               AS qtr_num,
        YEAR(fs.sale_date)                  AS yr,
        ROUND(SUM(fs.net_revenue), 2)       AS revenue
    FROM fact_sales fs
    JOIN dim_region  r ON fs.region_id = r.region_id
    GROUP BY r.region_name, QUARTER(fs.sale_date), YEAR(fs.sale_date)
),
qoq AS (
    SELECT
        region_name,
        quarter_label,
        revenue,
        LAG(revenue) OVER (
            PARTITION BY region_name
            ORDER BY yr, qtr_num
        )                                   AS prev_quarter_revenue
    FROM quarterly
)
SELECT
    region_name,
    quarter_label,
    revenue,
    prev_quarter_revenue,
    ROUND(
        (revenue - prev_quarter_revenue)
        / NULLIF(prev_quarter_revenue, 0) * 100
    , 1)                                    AS qoq_growth_pct
FROM qoq
ORDER BY region_name, quarter_label;


-- ──────────────────────────────────────────────────────────
--  KPI 10 │ Discount Impact Analysis
-- ──────────────────────────────────────────────────────────
SELECT
    CASE
        WHEN discount_pct = 0          THEN '0% (No Discount)'
        WHEN discount_pct <= 5         THEN '1–5%'
        WHEN discount_pct <= 10        THEN '6–10%'
        WHEN discount_pct <= 15        THEN '11–15%'
        WHEN discount_pct <= 20        THEN '16–20%'
        ELSE                                '20%+'
    END                                     AS discount_bucket,
    COUNT(*)                                AS transactions,
    ROUND(SUM(net_revenue), 2)              AS total_net_revenue,
    ROUND(SUM(discount_amount), 2)          AS total_discount_given,
    ROUND(AVG(quantity), 1)                 AS avg_qty_per_order,
    ROUND(
        SUM(fs.is_returned) * 100.0 / COUNT(*)
    , 2)                                    AS return_rate_pct
FROM fact_sales fs
GROUP BY discount_bucket
ORDER BY
    CASE discount_bucket
        WHEN '0% (No Discount)' THEN 1
        WHEN '1–5%'             THEN 2
        WHEN '6–10%'            THEN 3
        WHEN '11–15%'           THEN 4
        WHEN '16–20%'           THEN 5
        ELSE                         6
    END;


-- ──────────────────────────────────────────────────────────
--  ANALYSIS VIEW: v_regional_monthly_summary
--  Used as a reusable base for Power BI dataset
-- ──────────────────────────────────────────────────────────
CREATE OR REPLACE VIEW v_regional_monthly_summary AS
SELECT
    r.region_id,
    r.region_name,
    r.sales_manager,
    r.target_revenue / 12                   AS monthly_target,
    DATE_FORMAT(fs.sale_date, '%Y-%m')      AS sale_month,
    MONTH(fs.sale_date)                     AS month_num,
    YEAR(fs.sale_date)                      AS sale_year,
    p.category,
    fs.channel,
    SUM(fs.quantity)                        AS units_sold,
    ROUND(SUM(fs.gross_revenue), 2)         AS gross_revenue,
    ROUND(SUM(fs.discount_amount), 2)       AS total_discounts,
    ROUND(SUM(fs.net_revenue), 2)           AS net_revenue,
    COUNT(DISTINCT fs.order_id)             AS orders,
    SUM(fs.is_returned)                     AS returns_count,
    ROUND(SUM(fs.is_returned) * 100.0
          / COUNT(*), 2)                    AS return_rate_pct
FROM fact_sales   fs
JOIN dim_region    r ON fs.region_id  = r.region_id
JOIN dim_product   p ON fs.product_id = p.product_id
GROUP BY r.region_id, r.region_name, r.sales_manager,
         DATE_FORMAT(fs.sale_date,'%Y-%m'),
         MONTH(fs.sale_date), YEAR(fs.sale_date),
         p.category, fs.channel;

SELECT 'All KPI queries executed successfully.' AS status;
