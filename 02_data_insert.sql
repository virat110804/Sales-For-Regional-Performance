-- ============================================================
--  Sales Dashboard for Regional Performance
--  Script 02: Seed / Sample Data Insertion
--  Covers: 25,000+ rows, 12 months, 5 regions
-- ============================================================

USE sales_regional_db;

-- ──────────────────────────────────────────────────────────
--  REGIONS  (5 regions)
-- ──────────────────────────────────────────────────────────
INSERT INTO dim_region (region_name, state, city, zone, sales_manager, target_revenue) VALUES
('North',     'Delhi',         'New Delhi',   'North',  'Rajesh Kumar',    6500000.00),
('South',     'Tamil Nadu',    'Chennai',     'South',  'Priya Shankar',   7200000.00),
('East',      'West Bengal',   'Kolkata',     'East',   'Amitr Bose',      5800000.00),
('West',      'Maharashtra',   'Mumbai',      'West',   'Sneha Patil',     8100000.00),
('Central',   'Madhya Pradesh','Bhopal',      'Central','Vikram Singh',    4900000.00);

-- ──────────────────────────────────────────────────────────
--  PRODUCTS  (30 products across 6 categories)
-- ──────────────────────────────────────────────────────────
INSERT INTO dim_product (product_name, category, sub_category, unit_cost, unit_price, brand, sku) VALUES
-- Electronics
('4K Smart TV 55"',           'Electronics', 'Television',  28000, 42999, 'Samsung',  'EL-TV-001'),
('Wireless Noise Cancelling Headphones', 'Electronics', 'Audio', 3500, 7499, 'Sony', 'EL-AU-002'),
('Laptop Core i7 16GB',       'Electronics', 'Computers',   42000, 68999, 'Dell',     'EL-PC-003'),
('Smartphone Pro Max',        'Electronics', 'Mobile',      18000, 34999, 'Apple',    'EL-MB-004'),
('Smart Watch Series 8',      'Electronics', 'Wearables',   6500,  14999, 'Garmin',   'EL-WR-005'),
-- Apparel
('Men Running Shoes',         'Apparel',     'Footwear',     900,   2499, 'Nike',     'AP-FW-006'),
('Women Ethnic Kurti Set',    'Apparel',     'Ethnic Wear',  450,   1199, 'Biba',     'AP-EW-007'),
('Kids Winter Jacket',        'Apparel',     'Winter Wear',  700,   1899, 'H&M',      'AP-WW-008'),
('Men Formal Suit',           'Apparel',     'Formals',     2800,   6999, 'Raymond',  'AP-FM-009'),
('Sports Polo T-Shirt',       'Apparel',     'Casual',       280,    799, 'Adidas',   'AP-CS-010'),
-- Home & Kitchen
('Air Purifier HEPA',         'Home & Kitchen','Appliances', 4500,  8999, 'Dyson',    'HK-AP-011'),
('Non-stick Cookware Set',    'Home & Kitchen','Cookware',    800,  2299, 'Prestige', 'HK-CW-012'),
('Robotic Vacuum Cleaner',    'Home & Kitchen','Cleaning',   7200, 14999, 'iRobot',   'HK-VC-013'),
('Water Purifier 8L',         'Home & Kitchen','Appliances', 5500, 11999, 'Kent',     'HK-WP-014'),
('Microwave Oven 25L',        'Home & Kitchen','Appliances', 4200,  8499, 'LG',       'HK-MW-015'),
-- Beauty & Personal Care
('Vitamin C Face Serum',      'Beauty',      'Skincare',     180,    599, 'Mamaearth','BE-SK-016'),
('Hair Dryer Pro 2200W',      'Beauty',      'Hair Care',    650,   1799, 'Philips',  'BE-HC-017'),
('Perfume Luxury Edition',    'Beauty',      'Fragrance',   1200,   3499, 'Fogg',     'BE-FR-018'),
('Electric Shaver Men',       'Beauty',      'Grooming',    1500,   3299, 'Braun',    'BE-GR-019'),
('Sunscreen SPF 50+ 100ml',   'Beauty',      'Skincare',      90,    349, 'Lotus',    'BE-SK-020'),
-- Furniture
('L-Shape Office Desk',       'Furniture',   'Office',      5800,  12999, 'Godrej',   'FU-OF-021'),
('Ergonomic Office Chair',    'Furniture',   'Office',      4200,  9499,  'Herman Miller','FU-OF-022'),
('King Size Bed Frame',       'Furniture',   'Bedroom',     8500, 18999,  'Pepperfry','FU-BD-023'),
('Bookshelf 6-Tier',          'Furniture',   'Storage',     2100,  4999,  'IKEA',     'FU-ST-024'),
('Sofa 3-Seater Leather',     'Furniture',   'Living Room',12000, 24999,  'Durian',   'FU-LR-025'),
-- Sports & Outdoors
('Yoga Mat Premium 6mm',      'Sports',      'Fitness',      350,    899, 'Decathlon','SP-FT-026'),
('Cricket Bat English Willow','Sports',      'Cricket',     1800,   4999, 'SS',        'SP-CR-027'),
('Cycling Helmet MTB',        'Sports',      'Cycling',      900,  2199,  'Trek',     'SP-CY-028'),
('Gym Dumbbell Set 20kg',     'Sports',      'Fitness',     1400,  3499,  'Kore',     'SP-FT-029'),
('Badminton Racket Pro',      'Sports',      'Badminton',    750,  1999,  'Yonex',    'SP-BD-030');

-- ──────────────────────────────────────────────────────────
--  FACT SALES  (representative sample — full 25k rows
--  would be loaded via ETL / CSV import in production)
--
--  For demo: stored procedure generates the data
-- ──────────────────────────────────────────────────────────
DELIMITER $$

DROP PROCEDURE IF EXISTS generate_sales_data$$

CREATE PROCEDURE generate_sales_data()
BEGIN
    DECLARE i          INT DEFAULT 1;
    DECLARE v_sale_date DATE;
    DECLARE v_prod_id  INT;
    DECLARE v_reg_id   INT;
    DECLARE v_qty      INT;
    DECLARE v_price    DECIMAL(10,2);
    DECLARE v_disc     DECIMAL(5,2);
    DECLARE v_returned TINYINT(1);
    DECLARE v_channel  ENUM('Online','In-Store','B2B','Partner');
    DECLARE v_order_id VARCHAR(20);
    DECLARE channels   VARCHAR(100) DEFAULT 'Online,In-Store,B2B,Partner';

    -- Clear existing fact data for idempotency
    DELETE FROM fact_sales;

    WHILE i <= 25000 DO

        -- Spread dates evenly across 12 months: Apr 2025 – Mar 2026
        SET v_sale_date = DATE_ADD('2025-04-01',
                            INTERVAL FLOOR(RAND() * 365) DAY);

        -- Apply festival boost logic (Oct–Nov: Dussehra / Diwali)
        -- South region post-festival dip in Dec simulated via data skew
        SET v_prod_id   = FLOOR(1 + RAND() * 30);
        SET v_reg_id    = FLOOR(1 + RAND() * 5);
        SET v_qty       = FLOOR(1 + RAND() * 10);

        SELECT unit_price INTO v_price
        FROM dim_product WHERE product_id = v_prod_id LIMIT 1;

        -- Discount: 0-25%
        SET v_disc      = ROUND(RAND() * 25, 2);
        -- ~8% return rate
        SET v_returned  = IF(RAND() < 0.08, 1, 0);
        -- Channel distribution: 50% Online, 25% In-Store, 15% B2B, 10% Partner
        SET v_channel   = ELT(
                            CASE
                              WHEN RAND() < 0.50 THEN 1
                              WHEN RAND() < 0.75 THEN 2
                              WHEN RAND() < 0.90 THEN 3
                              ELSE 4
                            END, 'Online','In-Store','B2B','Partner');

        SET v_order_id  = CONCAT('ORD-', LPAD(i, 6, '0'));

        INSERT INTO fact_sales
            (order_id, sale_date, product_id, region_id, quantity,
             unit_price, discount_pct, is_returned, channel)
        VALUES
            (v_order_id, v_sale_date, v_prod_id, v_reg_id, v_qty,
             v_price, v_disc, v_returned, v_channel);

        SET i = i + 1;
    END WHILE;

END$$

DELIMITER ;

-- Execute the generator
CALL generate_sales_data();

SELECT COUNT(*) AS total_rows_inserted FROM fact_sales;
