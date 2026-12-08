USE NSE_Analytics_DW;
GO

-- View 1: Comprehensive Long-Term Investor Scorecard per NSE Stock
CREATE OR ALTER VIEW dbo.vw_stock_investor_scorecard AS
WITH PriceTrajectory AS (
    SELECT
        f.stock_code,
        f.trade_date,
        f.day_price,
        f.pct_change,
        f.volume_traded,
        f.kes_turnover,
        FIRST_VALUE(f.day_price) OVER (
            PARTITION BY f.stock_code ORDER BY f.trade_date ASC
        ) AS open_period_price,
        FIRST_VALUE(f.day_price) OVER (
            PARTITION BY f.stock_code ORDER BY f.trade_date DESC
        ) AS close_period_price,
        MAX(f.day_price) OVER (
            PARTITION BY f.stock_code ORDER BY f.trade_date ASC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS running_peak_price
    FROM dbo.fact_daily_trades f
    INNER JOIN dbo.dim_companies c ON f.stock_code = c.stock_code
    WHERE c.is_index = 0
),
DrawdownCalc AS (
    SELECT
        stock_code,
        open_period_price,
        close_period_price,
        day_price,
        pct_change,
        volume_traded,
        kes_turnover,
        CASE 
            WHEN running_peak_price > 0 
            THEN 100.0 * (day_price - running_peak_price) / running_peak_price 
            ELSE 0 
        END AS drawdown_pct
    FROM PriceTrajectory
)
SELECT
    d.stock_code,
    c.stock_name,
    c.market_sector,
    MAX(d.open_period_price) AS open_period_price,
    MAX(d.close_period_price) AS close_period_price,
    MIN(d.day_price) AS period_low_price,
    MAX(d.day_price) AS period_high_price,
    CAST(
        100.0 * (MAX(d.close_period_price) - MAX(d.open_period_price)) / NULLIF(MAX(d.open_period_price), 0)
        AS DECIMAL(8,2)
    ) AS total_return_pct,
    CAST(MIN(d.drawdown_pct) AS DECIMAL(8,2)) AS max_drawdown_pct,
    CAST(COALESCE(STDEV(d.pct_change), 0) AS DECIMAL(8,2)) AS daily_volatility_pct,
    SUM(d.volume_traded) AS total_shares_traded,
    SUM(d.kes_turnover) AS total_kes_turnover,
    SUM(CASE WHEN d.volume_traded > 0 THEN 1 ELSE 0 END) AS active_trading_days,
    COUNT(*) AS total_market_days,
    CAST(100.0 * SUM(CASE WHEN d.volume_traded > 0 THEN 1 ELSE 0 END) / COUNT(*) AS DECIMAL(5,2)) AS liquidity_activity_pct,
    CASE
        WHEN SUM(CASE WHEN d.volume_traded > 0 THEN 1 ELSE 0 END) >= 220 AND SUM(d.kes_turnover) >= 100000000 THEN 'Tier 1: High Liquidity (Blue-Chip)'
        WHEN SUM(CASE WHEN d.volume_traded > 0 THEN 1 ELSE 0 END) >= 150 THEN 'Tier 2: Moderate Liquidity'
        ELSE 'Tier 3: Thinly Traded (Exit Risk)'
    END AS liquidity_tier
FROM DrawdownCalc d
INNER JOIN dbo.dim_companies c ON d.stock_code = c.stock_code
GROUP BY d.stock_code, c.stock_name, c.market_sector;
GO

-- Test View 1: Check how many NSE stocks fall into each Liquidity Tier
SELECT 
    liquidity_tier,
    COUNT(*) AS stock_count,
    SUM(total_kes_turnover) AS tier_kes_turnover
FROM dbo.vw_stock_investor_scorecard
GROUP BY liquidity_tier
ORDER BY tier_kes_turnover DESC;
