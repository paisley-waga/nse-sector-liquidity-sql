USE NSE_Analytics_DW;
GO

-- Query 1: Sector-Level Liquidity, Turnover Share, and Trading Activity (Excluding Benchmark Indices)
SELECT 
    c.market_sector,
    COUNT(DISTINCT c.stock_code) AS listed_companies,
    SUM(f.volume_traded) AS total_shares_traded,
    SUM(f.kes_turnover) AS total_kes_turnover,
    CAST(
        100.0 * SUM(f.kes_turnover) / SUM(SUM(f.kes_turnover)) OVER () 
        AS DECIMAL(5,2)
    ) AS pct_market_turnover,
    CAST(
        100.0 * SUM(CASE WHEN f.volume_traded > 0 THEN 1 ELSE 0 END) / COUNT(*) 
        AS DECIMAL(5,2)
    ) AS pct_active_trading_days
FROM dbo.fact_daily_trades f
INNER JOIN dbo.dim_companies c ON f.stock_code = c.stock_code
WHERE c.is_index = 0
GROUP BY c.market_sector
ORDER BY total_kes_turnover DESC;

-- Query 2: Top 15 Most Liquid Individual Stocks by KES Turnover & Active Trading Days
SELECT TOP 15
    c.stock_code,
    c.stock_name,
    c.market_sector,
    MIN(f.day_price) AS period_low_kes,
    MAX(f.day_price) AS period_high_kes,
    SUM(f.volume_traded) AS total_shares_traded,
    SUM(f.kes_turnover) AS total_kes_turnover,
    SUM(CASE WHEN f.volume_traded > 0 THEN 1 ELSE 0 END) AS active_days,
    COUNT(*) AS total_market_days
FROM dbo.fact_daily_trades f
INNER JOIN dbo.dim_companies c ON f.stock_code = c.stock_code
WHERE c.is_index = 0
GROUP BY c.stock_code, c.stock_name, c.market_sector
ORDER BY total_kes_turnover DESC;
