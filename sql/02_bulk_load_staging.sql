USE NSE_Analytics_DW;
GO

-- 1. Load Market Sectors CSV
TRUNCATE TABLE dbo.stg_nse_sectors;
BULK INSERT dbo.stg_nse_sectors
FROM 'C:\Users\Administrator\PROJECTS\nse-sector-liquidity-sql\data\NSE_data_stock_market_sectors.csv'
WITH (
    FORMAT = 'CSV',
    FIRSTROW = 2,
    ROWTERMINATOR = '0x0a'
);
GO

-- 2. Load Daily Stock Prices CSV
TRUNCATE TABLE dbo.stg_nse_stocks;
BULK INSERT dbo.stg_nse_stocks
FROM 'C:\Users\Administrator\PROJECTS\nse-sector-liquidity-sql\data\NSE_data_all_stocks.csv'
WITH (
    FORMAT = 'CSV',
    FIRSTROW = 2,
    ROWTERMINATOR = '0x0a'
);
GO

-- 3. Verify row counts and preview sample records
SELECT 'stg_nse_sectors' AS table_name, COUNT(*) AS total_rows FROM dbo.stg_nse_sectors
UNION ALL
SELECT 'stg_nse_stocks'  AS table_name, COUNT(*) AS total_rows FROM dbo.stg_nse_stocks;

SELECT TOP 10 * FROM dbo.stg_nse_stocks;
