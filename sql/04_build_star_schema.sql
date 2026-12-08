USE NSE_Analytics_DW;
GO

-- Drop fact table first due to foreign key constraints
DROP TABLE IF EXISTS dbo.fact_daily_trades;
DROP TABLE IF EXISTS dbo.dim_companies;
DROP TABLE IF EXISTS dbo.dim_dates;
GO

-- 1. Create & Populate Company Dimension Table (filtering out trailing blank CSV rows)
CREATE TABLE dbo.dim_companies (
    stock_code    VARCHAR(20)  PRIMARY KEY,
    stock_name    VARCHAR(150) NOT NULL,
    market_sector VARCHAR(100) NOT NULL,
    is_index      BIT          NOT NULL
);

WITH CleanSectors AS (
    SELECT
        LTRIM(RTRIM(stock_code)) AS stock_code,
        LTRIM(RTRIM(stock_name)) AS stock_name,
        COALESCE(NULLIF(LTRIM(RTRIM(market_sector)), ''), 'Unassigned') AS market_sector,
        ROW_NUMBER() OVER (PARTITION BY LTRIM(RTRIM(stock_code)) ORDER BY LTRIM(RTRIM(stock_name))) AS rn
    FROM dbo.stg_nse_sectors
    WHERE NULLIF(LTRIM(RTRIM(stock_code)), '') IS NOT NULL
)
INSERT INTO dbo.dim_companies (stock_code, stock_name, market_sector, is_index)
SELECT
    stock_code,
    stock_name,
    market_sector,
    CASE 
        WHEN market_sector = 'Indices' OR stock_code LIKE '^%' THEN 1 
        ELSE 0 
    END AS is_index
FROM CleanSectors
WHERE rn = 1;
GO

-- 2. Create & Populate Date Dimension Table
CREATE TABLE dbo.dim_dates (
    trade_date    DATE        PRIMARY KEY,
    trade_year    INT         NOT NULL,
    trade_quarter INT         NOT NULL,
    trade_month   INT         NOT NULL,
    month_name    VARCHAR(15) NOT NULL,
    day_of_week   VARCHAR(15) NOT NULL
);

INSERT INTO dbo.dim_dates (trade_date, trade_year, trade_quarter, trade_month, month_name, day_of_week)
SELECT DISTINCT
    d.clean_date,
    YEAR(d.clean_date),
    DATEPART(QUARTER, d.clean_date),
    MONTH(d.clean_date),
    DATENAME(MONTH, d.clean_date),
    DATENAME(WEEKDAY, d.clean_date)
FROM (
    SELECT TRY_CONVERT(DATE, raw_date, 106) AS clean_date
    FROM dbo.stg_nse_stocks
) d
WHERE d.clean_date IS NOT NULL;
GO

-- 3. Create & Populate Daily Trades Fact Table
CREATE TABLE dbo.fact_daily_trades (
    trade_id      INT IDENTITY(1,1) PRIMARY KEY,
    trade_date    DATE           NOT NULL FOREIGN KEY REFERENCES dbo.dim_dates(trade_date),
    stock_code    VARCHAR(20)    NOT NULL FOREIGN KEY REFERENCES dbo.dim_companies(stock_code),
    low_12m       DECIMAL(18,2)  NULL,
    high_12m      DECIMAL(18,2)  NULL,
    day_low       DECIMAL(18,2)  NULL,
    day_high      DECIMAL(18,2)  NULL,
    day_price     DECIMAL(18,2)  NOT NULL,
    prev_price    DECIMAL(18,2)  NULL,
    price_change  DECIMAL(18,2)  NOT NULL,
    pct_change    DECIMAL(10,4)  NOT NULL,
    volume_traded BIGINT         NOT NULL,
    kes_turnover  DECIMAL(20,2)  NOT NULL
);

INSERT INTO dbo.fact_daily_trades (
    trade_date, stock_code, low_12m, high_12m, day_low, day_high,
    day_price, prev_price, price_change, pct_change, volume_traded, kes_turnover
)
SELECT
    TRY_CONVERT(DATE, raw_date, 106) AS trade_date,
    LTRIM(RTRIM(stock_code)) AS stock_code,
    TRY_CAST(REPLACE(low_12m, ',', '') AS DECIMAL(18,2)),
    TRY_CAST(REPLACE(high_12m, ',', '') AS DECIMAL(18,2)),
    TRY_CAST(REPLACE(day_low, ',', '') AS DECIMAL(18,2)),
    TRY_CAST(REPLACE(day_high, ',', '') AS DECIMAL(18,2)),
    TRY_CAST(REPLACE(day_price, ',', '') AS DECIMAL(18,2)),
    TRY_CAST(REPLACE(prev_price, ',', '') AS DECIMAL(18,2)),
    COALESCE(TRY_CAST(REPLACE(price_change, ',', '') AS DECIMAL(18,2)), 0.00),
    COALESCE(TRY_CAST(REPLACE(REPLACE(pct_change, '%', ''), ',', '') AS DECIMAL(10,4)), 0.0000),
    COALESCE(TRY_CAST(REPLACE(volume_raw, ',', '') AS BIGINT), 0),
    TRY_CAST(REPLACE(day_price, ',', '') AS DECIMAL(18,2)) * COALESCE(TRY_CAST(REPLACE(volume_raw, ',', '') AS BIGINT), 0)
FROM dbo.stg_nse_stocks
WHERE NULLIF(LTRIM(RTRIM(stock_code)), '') IS NOT NULL;
GO

-- 4. Verify Star Schema Row Counts & Sample Fact Rows
SELECT 'dim_companies'     AS table_name, COUNT(*) AS row_count FROM dbo.dim_companies
UNION ALL
SELECT 'dim_dates'         AS table_name, COUNT(*) AS row_count FROM dbo.dim_dates
UNION ALL
SELECT 'fact_daily_trades' AS table_name, COUNT(*) AS row_count FROM dbo.fact_daily_trades;

SELECT TOP 5 * FROM dbo.fact_daily_trades WHERE volume_traded > 0;
