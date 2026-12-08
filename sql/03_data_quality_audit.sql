USE NSE_Analytics_DW;
GO

-- 1. Check distinct market sectors and company count per sector
SELECT 
    COALESCE(NULLIF(LTRIM(RTRIM(market_sector)), ''), 'Unassigned') AS market_sector,
    COUNT(DISTINCT stock_code) AS company_count
FROM dbo.stg_nse_sectors
GROUP BY COALESCE(NULLIF(LTRIM(RTRIM(market_sector)), ''), 'Unassigned')
ORDER BY company_count DESC;

-- 2. Check for tickers in daily trades missing from the sectors table (including ^ indices)
SELECT DISTINCT 
    s.stock_code, 
    s.stock_name
FROM dbo.stg_nse_stocks s
LEFT JOIN dbo.stg_nse_sectors sec 
    ON LTRIM(RTRIM(s.stock_code)) = LTRIM(RTRIM(sec.stock_code))
WHERE sec.stock_code IS NULL
ORDER BY s.stock_code;

-- 3. Verify date range and check for any unparseable dates or closing prices
SELECT 
    MIN(TRY_CONVERT(DATE, raw_date, 106)) AS earliest_date,
    MAX(TRY_CONVERT(DATE, raw_date, 106)) AS latest_date,
    SUM(CASE WHEN TRY_CONVERT(DATE, raw_date, 106) IS NULL THEN 1 ELSE 0 END) AS bad_dates,
    SUM(CASE WHEN TRY_CAST(REPLACE(day_price, ',', '') AS DECIMAL(18,2)) IS NULL THEN 1 ELSE 0 END) AS non_numeric_prices
FROM dbo.stg_nse_stocks;
