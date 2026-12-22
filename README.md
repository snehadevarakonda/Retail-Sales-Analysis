# Retail Sales & Revenue Analysis

How much of the retailer's sales came from customers who ordered more than once? How sensitive are the results to missing IDs, identical rows and cancellations?

I used SQLite to analyse 541,909 invoice lines from the [UCI Online Retail dataset](https://archive.ics.uci.edu/dataset/352/online+retail). The figures below reflect the original imported rows. All amounts are in GBP.

## Findings

| Measure | Result |
|---|---:|
| Gross sales from positive quantities and prices | £10,666,684.54 |
| Highest recorded month, November 2011 | £1,509,496.33 |
| UK share of gross sales | 84.61% |
| Gross sales linked to a customer ID | £8,911,407.90 |
| Gross sales with no customer ID | £1,755,276.64 |

| Customer group | Customers | Gross sales | Share of identified sales |
|---|---:|---:|---:|
| One order | 1,493 | £616,311.73 | 6.92% |
| Two or more orders | 2,845 | £8,295,096.17 | 93.08% |

Repeat buyers made up 65.58% of the 4,338 identified customers and generated 93.08% of their sales. A useful next step would be to test a follow-up offer after a first purchase and compare second-order rates with a group that receives no offer. Customers who first bought near the end of the dataset had less time to return.

## What explains the cancellation spike?

Across the full period, [3,836 cancellation invoices](results/01.csv) represented 14.81% of all invoice numbers. The value of cancellations was **£896,812.49**, equal to 8.41% of gross sales. Subtracting these lines left **£9,769,872.05** before other adjustments.

![Monthly gross sales peaked in November 2011. Cancellation value peaked in the first nine days of December.](monthly.png)

In December 2011, [one invoice](results/15.csv) accounted for £168,469.60 of £205,124.67 in cancellations. The remaining 145 invoices totalled £36,655.07. Review that invoice before drawing conclusions about a change in customer behaviour.

The [largest cancellation category](results/07.csv) was Amazon fees (£235,281.59). Separate fees from merchandise before investigating quality issues. The [filtered item list](results/17.csv) shows why frequency matters too. The three-tier cakestand appeared on 180 cancellation invoices while the high-value paper craft item appeared on just one.

## Data quality and interpretation

- 135,080 rows lacked a customer ID. They count toward overall sales when quantity and price are positive. Customer analysis excludes them.
- 1,454 rows lacked a description. Product rankings exclude blank and missing descriptions. Check postage and manual charges before using item rankings to make stock decisions.
- 4,879 groups had matching values across all eight fields. Keeping one copy per group would remove 5,268 rows and lower gross sales by £24,573.74 to £10,642,110.80. Identical rows may represent real purchases, so the analysis keeps the original records.
- The import contained 9,288 cancellation lines and 10,624 negative quantity lines. A single cancellation invoice can include multiple lines. Query 01 counts distinct cancellation invoices. Query 03 separates other negative adjustments. The data does not establish which items physically came back or which original orders were fully cancelled.
- Query 02 measures cancellation documents as a share of all distinct invoice numbers. Query 04 subtracts positive-priced negative lines on C invoices from gross sales. This estimate excludes other adjustments. Neither measure links a cancellation to an original sale.
- The first record is 1 December 2010 and the last is 9 December 2011. The final month is incomplete.

## Run the analysis

Download the [original ZIP archive](https://archive.ics.uci.edu/static/public/352/online+retail.zip) and save it as `online_retail.zip` in this folder. With Python 3.10+ and SQLite 3.25+ run the following from the project directory. If you already have the imported database, skip the import step.

```powershell
python -m pip install openpyxl
python import_retail.py online_retail.zip
python export_results.py retail_sales.db
```

The importer creates a new database and refuses to overwrite an existing one. It stores dates as DD-MM-YYYY HH:MM. The exporter opens the database read-only and writes a timestamped directory. Compare it with the [17 saved results](results/). To regenerate the chart from the saved results, install matplotlib and run `python chart.py`.

You can also open [retail_analysis.sql](retail_analysis.sql) in VS Code and run any numbered block independently against the imported table.

| Queries | Purpose |
|---|---|
| 01–04 | Cancellation invoices, negative adjustments and value |
| 05–07 | Cancellations by month, country and item |
| 08–10 | Date coverage, missing values, duplicate impact and customer ID coverage |
| 11–14 | Repeat purchases, monthly trends, countries and top items |
| 15–17 | December invoice concentration, customer spending tiers and selected item cancellations |

## Validation

For the same import, the last running total in 12 should equal gross sales in 04 and 09. The two groups in 11 should add to the known-ID total in 10. Check 08 for positive cancellation lines before treating gross sales as free of cancellations. Round only after adding amounts to avoid small differences.


## Source

Chen, D. (2015). [Online Retail](https://doi.org/10.24432/C5BW33). UCI Machine Learning Repository. [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The CSV files contain grouped calculations from the original workbook. Raw transactions and customer IDs are excluded from the repository.
