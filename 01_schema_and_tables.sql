-- ============================================================
--  Sales Dashboard for Regional Performance
--  Script 01: Schema & Table Creation
--  Author  : Soubhagya
--  Date    : February 2026
-- ============================================================

-- ──────────────────────────────────────────────────────────
--  DATABASE
-- ──────────────────────────────────────────────────────────
CREATE DATABASE IF NOT EXISTS sales_regional_db;
USE sales_regional_db;

-- ──────────────────────────────────────────────────────────
--  TABLE 1: dim_product
--  Dimension table for product master data
-- ──────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS dim_product (
    product_id       INT PRIMARY KEY AUTO_INCREMENT,
    product_name     VARCHAR(150) NOT NULL,
    category         VARCHAR(80)  NOT NULL,
    sub_category     VARCHAR(80),
    unit_cost        DECIMAL(10, 2) NOT NULL,
    unit_price       DECIMAL(10, 2) NOT NULL,
    brand            VARCHAR(100),
    sku              VARCHAR(50) UNIQUE NOT NULL,
    created_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ──────────────────────────────────────────────────────────
--  TABLE 2: dim_region
--  Dimension table for geographic / regional master data
-- ──────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS dim_region (
    region_id        INT PRIMARY KEY AUTO_INCREMENT,
    region_name      VARCHAR(80)  NOT NULL,
    state            VARCHAR(80),
    city             VARCHAR(80),
    zone             VARCHAR(50),
    sales_manager    VARCHAR(100),
    target_revenue   DECIMAL(15, 2),
    created_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- ──────────────────────────────────────────────────────────
--  TABLE 3: fact_sales
--  Central fact table – one row per sales transaction line
-- ──────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS fact_sales (
    sale_id          INT PRIMARY KEY AUTO_INCREMENT,
    order_id         VARCHAR(20) NOT NULL,
    sale_date        DATE        NOT NULL,
    product_id       INT         NOT NULL,
    region_id        INT         NOT NULL,
    customer_id      VARCHAR(20),
    quantity         INT         NOT NULL DEFAULT 1,
    unit_price       DECIMAL(10, 2) NOT NULL,
    discount_pct     DECIMAL(5,  2) DEFAULT 0.00,
    gross_revenue    DECIMAL(15, 2) GENERATED ALWAYS AS
                         (quantity * unit_price) STORED,
    discount_amount  DECIMAL(15, 2) GENERATED ALWAYS AS
                         (quantity * unit_price * discount_pct / 100) STORED,
    net_revenue      DECIMAL(15, 2) GENERATED ALWAYS AS
                         (quantity * unit_price * (1 - discount_pct / 100)) STORED,
    is_returned      TINYINT(1)  DEFAULT 0,
    return_date      DATE,
    channel          ENUM('Online','In-Store','B2B','Partner') DEFAULT 'Online',
    created_at       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_sales_product FOREIGN KEY (product_id)
        REFERENCES dim_product(product_id),
    CONSTRAINT fk_sales_region  FOREIGN KEY (region_id)
        REFERENCES dim_region(region_id),

    INDEX idx_sale_date   (sale_date),
    INDEX idx_region      (region_id),
    INDEX idx_product     (product_id),
    INDEX idx_channel     (channel)
);

-- ──────────────────────────────────────────────────────────
--  TABLE 4: fact_returns  (optional detail table)
-- ──────────────────────────────────────────────────────────
CREATE TABLE IF NOT EXISTS fact_returns (
    return_id        INT PRIMARY KEY AUTO_INCREMENT,
    sale_id          INT NOT NULL,
    return_date      DATE NOT NULL,
    reason           VARCHAR(200),
    refund_amount    DECIMAL(15, 2),

    CONSTRAINT fk_returns_sale FOREIGN KEY (sale_id)
        REFERENCES fact_sales(sale_id)
);
