-- 1. Create dedicated database for Project #3
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = 'NSE_Analytics_DW')
BEGIN
    CREATE DATABASE NSE_Analytics_DW;
END
GO

USE NSE_Analytics_DW;
GO

-- 2. Create raw staging table for market sectors
DROP TABLE IF EXISTS dbo.stg_nse_sectors;
CREATE TABLE dbo.stg_nse_sectors (
    market_sector VARCHAR(100),
    stock_code    VARCHAR(20),
    stock_name    VARCHAR(150)
);
GO

-- 3. Create raw staging table for daily stock prices
DROP TABLE IF EXISTS dbo.stg_nse_stocks;
CREATE TABLE dbo.stg_nse_stocks (
    raw_date      VARCHAR(30),
    stock_code    VARCHAR(20),
    stock_name    VARCHAR(150),
    low_12m       VARCHAR(30),
    high_12m      VARCHAR(30),
    day_low       VARCHAR(30),
    day_high      VARCHAR(30),
    day_price     VARCHAR(30),
    prev_price    VARCHAR(30),
    price_change  VARCHAR(30),
    pct_change    VARCHAR(30),
    volume_raw    VARCHAR(30),
    adjust_raw    VARCHAR(30)
);
GO
