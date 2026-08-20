# Power BI Build Guide

Import the 3 CSVs from this folder into Power BI Desktop, then follow these steps.

---

## Step 1 — Load Data

**Get Data → Text/CSV**, load all three files:
- `dim_product.csv`
- `dim_region.csv`
- `fact_sales.csv`

---

## Step 2 — Model View (Star Schema)

Create these relationships manually if not auto-detected:

| From | To | Cardinality |
|---|---|---|
| `dim_product[product_id]` | `fact_sales[product_id]` | 1 to Many |
| `dim_region[region_id]` | `fact_sales[region_id]` | 1 to Many |

Then add a Calendar table:  
**Modeling → New Table** → paste:
```dax
dim_calendar = CALENDARAUTO()
```
Link `dim_calendar[Date]` → `fact_sales[sale_date]` (1 to Many).  
Right-click `dim_calendar` → **Mark as Date Table**.

---

## Step 3 — The 10 DAX Measures

Go to **Modeling → New Measure** and paste each formula below.

### 1. Gross Revenue
```dax
Gross Revenue = SUMX(fact_sales, fact_sales[quantity] * fact_sales[unit_price])
```

### 2. Total Discounts
```dax
Total Discounts = SUMX(fact_sales, fact_sales[quantity] * fact_sales[unit_price] * (fact_sales[discount_pct] / 100))
```

### 3. Net Revenue
```dax
Net Revenue = [Gross Revenue] - [Total Discounts]
```

### 4. Total Orders
```dax
Total Orders = DISTINCTCOUNT(fact_sales[order_id])
```

### 5. Units Sold
```dax
Units Sold = SUM(fact_sales[quantity])
```

### 6. Avg Order Value
```dax
Avg Order Value = DIVIDE([Net Revenue], [Total Orders], 0)
```

### 7. Return Rate %
```dax
Return Rate % = DIVIDE(SUM(fact_sales[is_returned]), COUNTROWS(fact_sales), 0)
```

### 8. Target Achievement %
```dax
Target Achievement % = DIVIDE([Net Revenue], SUM(dim_region[target]), 0)
```

### 9. Previous Quarter Revenue
```dax
Prev Quarter Revenue = CALCULATE([Net Revenue], PREVIOUSQUARTER(dim_calendar[Date]))
```

### 10. QoQ Growth %
```dax
QoQ Growth % = DIVIDE([Net Revenue] - [Prev Quarter Revenue], [Prev Quarter Revenue], 0)
```

---

## Step 4 — Build the 5 Report Pages

| Page | Visuals |
|---|---|
| **Overview** | 6 Card KPIs · Line Chart (Monthly Revenue by Region) · Donut (Channel Mix) · Bar (Category Yield) |
| **Regional** | Table/Matrix with region rows · Bar chart (Target vs Actual) · Line (QoQ Growth) |
| **Products** | Bar chart (Top 10 SKUs) · Clustered bar (Discount vs Return Rate) · Matrix heatmap |
| **Returns** | Bar (Return Rate by Region) · Line (Monthly Returns Trend) · Scatter |
| **Insights** | Card (14.2% drop highlight) · Annotated line chart (South Dec 2025) · Smart Narrative |

---

## Step 5 — Add Slicers

On every page, add slicers for:
- `dim_region[region_name]`
- `dim_product[category]`
- `fact_sales[channel]`
- `dim_calendar[Year]` and `dim_calendar[MonthName]`

---

## Step 6 — Dark Theme

Go to **View → Themes → Customize** and set:
- Background: `#070912`
- Card background: `#0B0E1D`
- Accent colors: `#00F0FF`, `#7000FF`, `#00FF94`, `#FF0055`, `#FFB800`

---

Save as `SalesIQ_Dashboard.pbix`. Done.
