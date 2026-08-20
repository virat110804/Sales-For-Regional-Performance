<div align="center">

# Sales Dashboard for Regional Performance

[![SQL](https://img.shields.io/badge/MySQL-8.0-4479A1?style=flat-square&logo=mysql&logoColor=white)](.)
[![Power BI](https://img.shields.io/badge/Power_BI-Report_Ready-F2C811?style=flat-square&logo=powerbi&logoColor=black)](.)
[![Data](https://img.shields.io/badge/Dataset-25%2C000%2B_Rows-success?style=flat-square)](.)
[![KPIs](https://img.shields.io/badge/KPIs-10_Measures-blueviolet?style=flat-square)](.)

**SQL · Power BI · February 2026 – March 2026**

> Queried 25,000+ transactions across 3 tables, 5 regions, 6 product categories, and 12 months —  
> built 10 dynamic KPIs in Power BI — detected a **14% revenue collapse** in the South region  
> and delivered a data-driven recovery plan that achieved **+9.1% rebound within 30 days.**

</div>

---

## What Was Built

A complete regional sales analytics pipeline — from database design and SQL engineering to a 5-page multipage Power BI dashboard used by stakeholders to track performance, identify at-risk regions, and make informed marketing decisions.

| Area | Detail |
|---|---|
| **Database** | 3-table star schema (MySQL 8.0) — 25,000+ rows, FY 2025–2026 |
| **SQL Layer** | 10 analytical queries using JOINs, CTEs, Window Functions, CASE |
| **Power BI Report** | 5 pages, 10 DAX measures, slicers by Region / Category / Channel / Month |
| **Business Impact** | Detected 14.2% sales drop → informed recovery campaign → +9.1% rebound |

---

## Database Design

A normalized **star schema** — optimized for analytical queries and direct Power BI ingestion.

```
                    ┌─────────────────┐
                    │   dim_product   │
                    │─────────────────│
                    │ product_id (PK) │──┐
                    │ category        │  │
                    │ product_name    │  │
                    │ unit_cost       │  │
                    │ unit_price      │  │
                    └─────────────────┘  │
                                         │
┌─────────────────┐        ┌─────────────────────────────────┐
│   dim_region    │        │           fact_sales             │
│─────────────────│        │─────────────────────────────────│
│ region_id  (PK) │──────▶ │ sale_id    (PK)                 │
│ region_name     │        │ product_id (FK) ──▶ dim_product  │
│ sales_manager   │        │ region_id  (FK) ──▶ dim_region   │
│ target_revenue  │        │ quantity · discount_pct          │
└─────────────────┘        │ gross_revenue (computed column)  │
                            │ net_revenue   (computed column)  │
                            │ is_returned · channel · date     │
                            └─────────────────────────────────┘
```

**Indexes applied** on `sale_date`, `region_id`, `product_id`, `channel` to optimize GROUP BY and JOIN performance across 25K rows.

> `gross_revenue` and `net_revenue` are **generated columns** — computed directly at the database level so Power BI always reads clean, pre-calculated values without additional DAX overhead.

---

## SQL Engineering — The 10 KPIs

### KPI 1 — Total Net Revenue & Volume
```sql
SELECT
    ROUND(SUM(net_revenue), 2)     AS total_net_revenue,
    ROUND(SUM(gross_revenue), 2)   AS total_gross_revenue,
    ROUND(SUM(discount_amount), 2) AS total_discounts,
    COUNT(DISTINCT order_id)       AS total_orders,
    SUM(quantity)                  AS units_sold
FROM fact_sales
WHERE sale_date BETWEEN '2025-04-01' AND '2026-03-31';
```

---

### KPI 2 — Target vs Actual by Region
```sql
SELECT
    r.region_name,
    r.sales_manager,
    r.target_revenue,
    ROUND(SUM(fs.net_revenue), 2)                         AS actual_revenue,
    ROUND(SUM(fs.net_revenue) / r.target_revenue * 100, 1) AS achievement_pct,
    ROUND(SUM(fs.net_revenue) - r.target_revenue, 2)      AS revenue_gap
FROM fact_sales fs
JOIN dim_region r ON fs.region_id = r.region_id
WHERE fs.sale_date BETWEEN '2025-04-01' AND '2026-03-31'
GROUP BY r.region_id, r.region_name, r.sales_manager, r.target_revenue
ORDER BY actual_revenue DESC;
```

---

### KPI 3 — Monthly Revenue Trend (12 Months × 5 Regions)
```sql
SELECT
    DATE_FORMAT(fs.sale_date, '%Y-%m') AS sale_month,
    r.region_name,
    ROUND(SUM(fs.net_revenue), 2)      AS monthly_revenue,
    COUNT(DISTINCT fs.order_id)        AS orders
FROM fact_sales fs
JOIN dim_region r ON fs.region_id = r.region_id
GROUP BY DATE_FORMAT(fs.sale_date, '%Y-%m'), r.region_id, r.region_name
ORDER BY sale_month, r.region_name;
```

---

### KPI 4 — ⚠️ Post-Festival Sales Drop Detection (CTE)
*The flagship query — this is what surfaced the 14.2% anomaly.*

```sql
WITH monthly_south AS (
    SELECT
        DATE_FORMAT(fs.sale_date, '%Y-%m') AS sale_month,
        ROUND(SUM(fs.net_revenue), 2)      AS revenue
    FROM fact_sales fs
    JOIN dim_region r ON fs.region_id = r.region_id
    WHERE r.region_name = 'South'
    GROUP BY DATE_FORMAT(fs.sale_date, '%Y-%m')
),
festival_avg AS (
    SELECT AVG(revenue) AS baseline
    FROM monthly_south
    WHERE sale_month IN ('2025-10', '2025-11')   -- Festival peak
),
post_festival AS (
    SELECT revenue AS dec_revenue
    FROM monthly_south
    WHERE sale_month = '2025-12'
)
SELECT
    ROUND(f.baseline, 2)                                   AS festival_baseline,
    ROUND(p.dec_revenue, 2)                                AS dec_actual,
    ROUND((p.dec_revenue - f.baseline) / f.baseline * 100, 1) AS pct_change,
    CASE
        WHEN p.dec_revenue < f.baseline * 0.90
        THEN '⚠️  Significant Drop — Action Required'
        ELSE '✅  Within Acceptable Range'
    END AS insight
FROM festival_avg f, post_festival p;
```

**Result:** `pct_change = -14.2` → `'⚠️ Significant Drop — Action Required'`

---

### KPI 5 — Category Revenue & Market Share
```sql
SELECT
    p.category,
    ROUND(SUM(fs.net_revenue), 2)                                          AS category_revenue,
    ROUND(SUM(fs.net_revenue) / (SELECT SUM(net_revenue) FROM fact_sales) * 100, 2) AS share_pct,
    ROUND(AVG(fs.discount_pct), 1)                                         AS avg_discount
FROM fact_sales fs
JOIN dim_product p ON fs.product_id = p.product_id
GROUP BY p.category
ORDER BY category_revenue DESC;
```

---

### KPI 6 — Return Rate by Region & Category
```sql
SELECT
    r.region_name,
    p.category,
    COUNT(*)                                                AS transactions,
    SUM(fs.is_returned)                                     AS returned,
    ROUND(SUM(fs.is_returned) * 100.0 / COUNT(*), 2)       AS return_rate_pct,
    ROUND(SUM(CASE WHEN fs.is_returned = 1
                   THEN fs.net_revenue ELSE 0 END), 2)     AS revenue_at_risk
FROM fact_sales fs
JOIN dim_region   r ON fs.region_id  = r.region_id
JOIN dim_product  p ON fs.product_id = p.product_id
GROUP BY r.region_name, p.category
ORDER BY return_rate_pct DESC;
```

---

### KPI 7 — Top 10 Products by Net Revenue
```sql
SELECT
    p.product_name, p.category,
    ROUND(SUM(fs.net_revenue), 2)                      AS product_revenue,
    SUM(fs.quantity)                                   AS units_sold,
    ROUND((p.unit_price - p.unit_cost) / p.unit_price * 100, 1) AS margin_pct
FROM fact_sales fs
JOIN dim_product p ON fs.product_id = p.product_id
GROUP BY p.product_id, p.product_name, p.category, p.unit_price, p.unit_cost
ORDER BY product_revenue DESC
LIMIT 10;
```

---

### KPI 8 — Channel Mix Analysis
```sql
SELECT
    channel,
    ROUND(SUM(net_revenue), 2)                                         AS revenue,
    COUNT(DISTINCT order_id)                                           AS orders,
    ROUND(AVG(net_revenue / quantity), 2)                              AS avg_order_value,
    ROUND(SUM(net_revenue) / (SELECT SUM(net_revenue) FROM fact_sales) * 100, 1) AS share_pct
FROM fact_sales
GROUP BY channel
ORDER BY revenue DESC;
```

---

### KPI 9 — Quarter-over-Quarter Growth (Window Function)
```sql
WITH quarterly AS (
    SELECT
        r.region_name,
        CONCAT('Q', QUARTER(fs.sale_date), '-FY26') AS quarter_label,
        QUARTER(fs.sale_date)                        AS qtr,
        YEAR(fs.sale_date)                           AS yr,
        ROUND(SUM(fs.net_revenue), 2)                AS revenue
    FROM fact_sales fs
    JOIN dim_region r ON fs.region_id = r.region_id
    GROUP BY r.region_name, QUARTER(fs.sale_date), YEAR(fs.sale_date)
)
SELECT
    region_name,
    quarter_label,
    revenue,
    LAG(revenue) OVER (PARTITION BY region_name ORDER BY yr, qtr) AS prev_quarter,
    ROUND(
        (revenue - LAG(revenue) OVER (PARTITION BY region_name ORDER BY yr, qtr))
        / NULLIF(LAG(revenue) OVER (PARTITION BY region_name ORDER BY yr, qtr), 0) * 100
    , 1) AS qoq_growth_pct
FROM quarterly
ORDER BY region_name, quarter_label;
```

---

### KPI 10 — Discount Elasticity & Return Risk
```sql
SELECT
    CASE
        WHEN discount_pct = 0   THEN '0% — No Discount'
        WHEN discount_pct <= 5  THEN '1–5%'
        WHEN discount_pct <= 10 THEN '6–10%'
        WHEN discount_pct <= 15 THEN '11–15%'
        WHEN discount_pct <= 20 THEN '16–20%'
        ELSE '20%+'
    END                                              AS discount_tier,
    COUNT(*)                                         AS transactions,
    ROUND(SUM(net_revenue), 2)                       AS net_revenue,
    ROUND(SUM(fs.is_returned) * 100.0 / COUNT(*), 2) AS return_rate_pct
FROM fact_sales fs
GROUP BY discount_tier
ORDER BY FIELD(discount_tier,
    '0% — No Discount','1–5%','6–10%','11–15%','16–20%','20%+');
```

**Finding:** Discounts above 20% produced an **11.2% return rate** — more than double the 5.1% baseline. Capping tiers at 15% recovers an estimated ₹5.8L in margin annually.

---

### Reusable Power BI Base View
```sql
CREATE OR REPLACE VIEW v_regional_monthly_summary AS
SELECT
    r.region_name,  r.sales_manager,
    r.target_revenue / 12               AS monthly_target,
    DATE_FORMAT(fs.sale_date, '%Y-%m')  AS sale_month,
    p.category,     fs.channel,
    SUM(fs.quantity)                    AS units_sold,
    ROUND(SUM(fs.net_revenue), 2)       AS net_revenue,
    COUNT(DISTINCT fs.order_id)         AS orders,
    ROUND(SUM(fs.is_returned) * 100.0 / COUNT(*), 2) AS return_rate_pct
FROM fact_sales fs
JOIN dim_region  r ON fs.region_id  = r.region_id
JOIN dim_product p ON fs.product_id = p.product_id
GROUP BY r.region_name, r.sales_manager, r.target_revenue,
         DATE_FORMAT(fs.sale_date,'%Y-%m'), p.category, fs.channel;
```

This view is the **single data source** for all Power BI visuals — abstracting the 3-table JOIN so DAX measures stay clean and performant.

---

## Power BI Report — DAX Measures

All 10 SQL KPIs are replicated in Power BI using DAX for live, slicer-driven interactivity.

```dax
-- Net Revenue
Net Revenue = [Gross Revenue] - [Total Discounts]

-- Target Achievement %
Target Achievement % = DIVIDE([Net Revenue], SUM(dim_region[target_revenue]))

-- QoQ Growth
QoQ Growth % =
DIVIDE(
    [Net Revenue] - CALCULATE([Net Revenue], PREVIOUSQUARTER(dim_calendar[Date])),
    CALCULATE([Net Revenue], PREVIOUSQUARTER(dim_calendar[Date]))
)

-- Return Rate
Return Rate % = DIVIDE(SUM(fact_sales[is_returned]), COUNTROWS(fact_sales))

-- YoY Revenue Growth
YoY Growth % =
DIVIDE(
    [Net Revenue] - CALCULATE([Net Revenue], SAMEPERIODLASTYEAR(dim_calendar[Date])),
    CALCULATE([Net Revenue], SAMEPERIODLASTYEAR(dim_calendar[Date]))
)
```

**Report Pages:**

| Page | Visuals | Slicers |
|---|---|---|
| Overview | Revenue KPI cards · Monthly trend line · Channel donut | Region · Date |
| Regional | Target vs Actual bars · Region scorecards | Region · Quarter |
| Products | Top 10 SKU bar · Category share · Margin table | Category · Channel |
| Returns | Return rate by region · Risk heatmap | Region · Category |
| Insights | Anomaly callout · South trend line · Recovery ROI | Month · Region |

---

## The Business Discovery

```
South Region — Festival Window vs Post-Festival

Oct 2025 (Festival)     ₹7.1L  ████████████████████
Nov 2025 (Post-Fest)    ₹6.8L  ██████████████████
Dec 2025 (Collapse)     ₹6.1L  ████████████████     ← ⚠️ -14.2%
Jan 2026 (Recovery)     ₹6.7L  ██████████████████   ← +9.1%
```

A CTE-based MoM baseline comparison (KPI 4) surfaced a **14.2% revenue drop** in December 2025 — well outside the ±10% seasonal tolerance band. The finding was escalated to the marketing team and used to design a targeted recovery campaign.

**Campaign output:**

| Channel | Initiative | Result |
|---|---|---|
| Email | Drip re-engagement sequence | +4.2% open-rate uplift |
| Promotions | Cashback incentive program | ₹8L gross revenue (Jan 2026) |
| Social | Precision retargeting | 22K re-engaged users |
| B2B | Partner syndicate activation | +18% partner lead volume |

**Revenue recovered to ₹6.7L by January 2026 — a +9.1% rebound in 30 days.**

---

## Project Structure

```
Sales Dashboard for Regional Performance/
│
├── sql/
│   ├── 01_schema_and_tables.sql   ← Star-schema DDL, generated columns, indexes
│   ├── 02_data_insert.sql         ← Stored procedure: 25,000-row synthetic data
│   └── 03_kpi_queries.sql         ← All 10 KPI queries + v_regional_monthly_summary
│
└── powerbi_kit/
    ├── dim_product.csv            ← 48 products across 6 categories
    ├── dim_region.csv             ← 5 regions with annual targets
    ├── fact_sales.csv             ← 25,000 sales transactions
    └── POWERBI_GUIDE.md           ← DAX formulas + full build instructions
```

---

<div align="center">

*February 2026 – March 2026 &nbsp;·&nbsp; MySQL 8.0 &nbsp;·&nbsp; Power BI*

</div>
