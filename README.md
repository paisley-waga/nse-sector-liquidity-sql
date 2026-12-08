# Nairobi Securities Exchange (NSE) Sector Liquidity & Investor Risk Tracker

An end-to-end **SQL Server (`T-SQL`) + Power BI** financial analytics project evaluating sector liquidity concentration, trading exit risk, maximum drawdown, and return volatility across **64 listed equities and 7 market indices** on the Nairobi Securities Exchange (NSE).

![NSE Power BI Dashboard](figures/nse_powerbi_dashboard.png)

## Key Analytical Findings
- **Extreme Sector Liquidity Concentration (96.2% in 3 Sectors):** Telecommunication & Technology (`SCOM`, **48.28%** / KES 71.78B), Banking (**38.05%** / KES 56.57B), and Manufacturing & Allied (**9.87%** / KES 14.68B) generate over 96% of total KES equity turnover (**KES 148.66B**).
- **Three-Tier Liquidity Segmentation:** Out of 64 listed equities, only **20 Tier 1 Blue-Chip stocks** account for **KES 139.54B (~93.9%)** of turnover, while **21 Tier 3 stocks** trade infrequently (high retail exit risk).
- **Risk-Adjusted Resilience:** Window-function drawdown tracking (`MAX() OVER`) highlights how counters such as `CARB` (+47.92% return, -18.26% max drawdown) and `SCOM` (+9.42% return, 1.24% daily volatility) preserved capital better than high-drawdown counters during market stress.

## Architecture & Repository Structure
- `data/` — Raw NSE daily stock trading records (`17,892` rows) and market sector classifications.
- `sql/01_staging_setup.sql` — Database creation (`NSE_Analytics_DW`) and raw `VARCHAR` staging tables.
- `sql/02_bulk_load_staging.sql` — Automated `BULK INSERT` CSV ingestion pipeline.
- `sql/03_data_quality_audit.sql` — Read-only profiling for orphan tickers, date parsing, and non-numeric placeholders.
- `sql/04_build_star_schema.sql` — Star Schema ETL (`dim_companies`, `dim_dates`, `fact_daily_trades`) with primary/foreign key constraints.
- `sql/05_exploratory_analysis.sql` — Sector liquidity share (`SUM OVER`) and top liquid equities rankings.
- `sql/06_cte_window_risk_metrics.sql` — Multi-CTE pipeline calculating cumulative returns, daily volatility (`STDEV`), and running peak-to-trough Maximum Drawdown.
- `sql/07_create_analytical_views.sql` — Production SQL View (`vw_stock_investor_scorecard`) classifying equities into Liquidity Tiers.
- `powerbi/nse_liquidity_tracker.pbix` — Interactive Power BI Desktop Star Schema data model, DAX measures, and executive dashboard.
