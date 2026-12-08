USE NSE_Analytics_DW;
GO

-- Query 3: Risk, Return, Volatility & Maximum Drawdown per Liquid Stock (Active >= 200 Days)
WITH PriceTrajectory AS (
    SELECT
        f.stock_code,
        f.trade_date,
        f.day_price,
        f.pct_change,
        f.volume_traded,
        FIRST_VALUE(f.day_price) OVER (
            PARTITION BY f.stock_code ORDER BY f.trade_date ASC
        ) AS start_price,
        FIRST_VALUE(f.day_price) OVER (
            PARTITION BY f.stock_code ORDER BY f.trade_date DESC
        ) AS end_price,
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
        start_price,
        end_price,
        day_price,
        pct_change,
        volume_traded,
        CASE 
            WHEN running_peak_price > 0 
            THEN 100.0 * (day_price - running_peak_price) / running_peak_price 
            ELSE 0 
        END AS drawdown_pct
    FROM PriceTrajectory
)
SELECT TOP 15
    d.stock_code,
    c.stock_name,
    c.market_sector,
    MAX(d.start_price) AS open_year_price,
    MAX(d.end_price) AS close_year_price,
    CAST(100.0 * (MAX(d.end_price) - MAX(d.start_price)) / MAX(d.start_price) AS DECIMAL(6,2)) AS annual_return_pct,
    CAST(MIN(d.drawdown_pct) AS DECIMAL(6,2)) AS max_drawdown_pct,
    CAST(STDEV(d.pct_change) AS DECIMAL(6,2)) AS daily_volatility_pct,
    SUM(CASE WHEN d.volume_traded > 0 THEN 1 ELSE 0 END) AS active_days
FROM DrawdownCalc d
INNER JOIN dbo.dim_companies c ON d.stock_code = c.stock_code
GROUP BY d.stock_code, c.stock_name, c.market_sector
HAVING SUM(CASE WHEN d.volume_traded > 0 THEN 1 ELSE 0 END) >= 200
ORDER BY annual_return_pct DESC;
