# Hajj & Umrah Data Analysis

End-to-end data analysis project covering **42,000 pilgrims** from **15 countries** across the 2022–2026 Hajj and Umrah seasons, built with **SQL, Python, and Power BI**.

## Tools & workflow

| Stage | Tool | What was done |
|---|---|---|
| Database & analysis | SQL (SQLite) | Star-schema database with primary/foreign keys and checks, plus 20 numbered analysis queries (joins, CTEs, `RANK`, `LAG`) |
| Cleaning & exploration | Python (pandas, matplotlib) | Duplicate removal, category standardization, missing-value handling, exploratory analysis and charts |
| Dashboard | Power BI | 4-page interactive dashboard, 7-table data model, 6 relationships, 29 DAX measures |

## Key findings

- **42,000 pilgrims** — Hajj 20,894 (49.7%) vs Umrah 21,106 (50.3%), stable across 2022–2026.
- Top countries: Indonesia 6,194, Saudi Arabia 5,926, Pakistan 5,171, India 4,210, **Egypt 5th with 3,405 (8.1%)**.
- Average age **49 years**; 32.7% of pilgrims are aged 60+.
- Average stay: **Hajj 20.5 days vs Umrah 8.5 days**.
- Average service rating **3.01 / 5** — the weakness is general across all service types, not one specific service.
- Average waiting time at sites **127 minutes**; 26.1% of visits wait over 3 hours.
- Data-quality note: the Kaaba appears in the sites table with **0 recorded visits**, flagged as a completeness issue.

## Data cleaning

- Removed exact duplicate rows only (Pilgrims 42,336 → 42,000; Site visits 126,580 → 125,576).
- Standardized category casing and trimmed whitespace.
- Missing values were left as NULL (no imputation) and excluded only from the affected column's calculations, with coverage documented.
- Range and IQR checks found no numeric outliers; all foreign keys validated.

## Repository structure

```
sql/        Schema, cleaning steps, and the 20 analysis queries
python/     Analysis notebook (executed, with charts) and script
powerbi/    DAX measures, Power Query steps, and build guide (Arabic)
data/       Cleaned model tables (3 dimensions + 4 facts) as CSV
results_summary.md   Full results summary
```

## Author

**Zeiad Tarek** — Data Analyst | Excel · SQL · Python · Power BI
