# Olist E-Commerce Analytics: Sales, Customers and Delivery

An end-to-end analytics project on a Brazilian e-commerce marketplace. Raw CSV files are loaded into **MySQL** with **Python**, cleaned and modelled with **SQL**, analysed in **Python (pandas)**, and presented in a two-page **Power BI** dashboard.

![Dashboard page 1](images/dashboard_page1.png)
![Dashboard page 2](images/dashboard_page2.png)

## Business questions

1. How much revenue does the marketplace make, and how is it growing month by month?
2. Which product categories and states drive the most revenue?
3. How do customers pay?
4. Do late deliveries hurt customer reviews?
5. How many customers come back, and how can customers be segmented?
6. Which sellers earn the most, and what happens to orders that are not delivered?

## Key findings

- **Revenue:** R$ 13.2M from 96,478 delivered orders and 93,358 unique customers. The average order value is R$ 137.
- **Growth:** monthly revenue grew about 7.5x, from R$ 112K in January 2017 to R$ 839K in August 2018. The biggest jump was November 2017 (+52% month over month), which is consistent with Black Friday.
- **Categories:** health & beauty, watches & gifts and bed/bath/table lead on revenue. The top 10 categories make up about 62% of revenue.
- **Geography:** São Paulo alone generates about 38% of revenue (R$ 5.07M), and SP, RJ and MG together about 63%.
- **Payments:** credit cards account for about 78% of payment value and boleto (bank slip) for about 18%.
- **Delivery and reviews:** 6.8% of delivered orders arrive late. Late orders average a review of **2.27**, against **4.29** for on-time orders, and take 33.9 days versus 10.9 days.
- **Retention:** only about **3%** of customers place a second order, so repeat purchase is the biggest opportunity.
- **Failed orders:** about 3% of all orders are never delivered, mostly shipped but not delivered, canceled or unavailable.

## Recommendations

1. **Fix late deliveries first.** Late orders are only about 7% of orders but cut average ratings roughly in half. Improving delivery estimates and logistics in slow regions would protect reviews.
2. **Build a retention programme.** With 3% repeat customers, even a small increase in second orders (email offers, loyalty points) would add significant revenue.
3. **Reduce dependence on São Paulo.** Test marketing and seller recruitment in the next largest states (RJ, MG, RS, PR).
4. **Plan for peaks.** Prepare stock and delivery capacity before November.

## Dataset

- **Source:** [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle. It is a public, anonymised dataset.
- **Size:** about 100,000 orders placed between 2016 and 2018.
- **Currency:** Brazilian Real (R$).
- **Tables used (8):** orders, order items, payments, reviews, customers, products, sellers and a category-name translation table.
- **Analysis period:** January 2017 to August 2018. The months at the very start and end of the data are incomplete, so they are excluded from trends.

## Tools

| Area | Tools |
| --- | --- |
| Database | MySQL 8, MySQL Workbench |
| Data loading and analysis | Python, pandas, SQLAlchemy, PyMySQL, Matplotlib, Jupyter (in VS Code) |
| Visualisation | Power BI Desktop, DAX |
| Version control | Git, GitHub |

## Workflow

```
Kaggle CSV files
      |
      v
Python (pandas + SQLAlchemy)  ->  MySQL: raw_ tables (untouched)
      |
      v
SQL cleaning  ->  clean_ tables  ->  views (fact_sales, fact_orders, fact_payments)
      |
      +--> SQL analysis (9 business queries)
      +--> Python analysis (charts, RFM segmentation)  ->  rfm_segments table
      |
      v
Power BI (star schema, DAX measures)  ->  2-page dashboard
```

## Data cleaning (SQL)

Raw tables are never edited. Cleaning happens in separate `clean_` tables.

| Issue found | What I did | Why |
| --- | --- | --- |
| Dates loaded as text | Converted to `DATETIME` / `DATE` | Needed for date calculations |
| Missing delivery dates | Kept as `NULL` | The order may not be delivered, so no dates were invented |
| Products with no category | Labelled `unknown` | Keeps their revenue in totals |
| Categories with no English name | Kept the Portuguese name | No data lost |
| Several reviews for one order | Kept the latest, using `ROW_NUMBER()` | Avoids double counting |
| Zero or undefined payments | Removed | They carry no sales value |
| Joins were slow | Added primary keys and indexes | Faster queries |

## Data model

Three analysis views are built on the clean tables:

- `fact_sales`: one row per item sold, delivered orders only. **Revenue = item price, excluding freight.**
- `fact_orders`: one row per order, with delivery days, a late-delivery flag and the review score.
- `fact_payments`: one row per payment, delivered orders only.

In Power BI the model is a **star schema**: a `dim_date` table links to all three fact tables, and customers, products and sellers link to `fact_sales`. There are no relationships between fact tables, which avoids ambiguous filter paths.

**Important modelling choice:** items and payments are kept in separate views. Joining them directly repeats rows, because one order can have several items and several payments, and that would inflate revenue.

## Dashboard

**Page 1: Sales overview.** KPI cards (revenue, orders, customers, average order value), monthly revenue trend, top 10 categories, top 10 states and payment types, with state and year slicers.

**Page 2: Customers and delivery.** Delivery and review KPIs, orders not delivered by status (treemap), top 10 sellers, RFM customer segments and average review for on-time versus late orders.

## Repository structure

```
ecommerce_project/
  data/            CSV files (not uploaded; download from Kaggle)
  sql/
    01_cleaning.sql    clean tables and views
    02_analysis.sql    9 business queries
  notebooks/
    01_load.ipynb      loads CSVs into MySQL
    02_analysis.ipynb  analysis, charts and RFM segmentation
  dashboard/
    ecommerce.pbix     Power BI report
  images/              dashboard screenshots and charts
  README.md
```

## How to run

1. Download the dataset from Kaggle into `data/`.
2. Create the MySQL database `olist`, then run `notebooks/01_load.ipynb`.
3. Run `sql/01_cleaning.sql`, then `notebooks/02_analysis.ipynb`.
4. Open `dashboard/ecommerce.pbix` in Power BI Desktop and point it at your local MySQL server.

Install the Python libraries with `python -m pip install pandas sqlalchemy pymysql cryptography matplotlib ipykernel`. The MySQL password is requested at run time and is never stored in the code.

## Methodology notes and limitations

- **Revenue** is item price on delivered orders and excludes freight. Payment totals include freight, so they are higher than revenue.
- The **Payment type** table is not filtered by the state slicer, because payments are not linked to customers in the model.
- **RFM segmentation:** customers are scored on recency and spend in quartiles. Most customers buy only once, so anyone with more than one order is placed in a separate "Repeat" segment.
- The data has **no cost information**, so profit cannot be calculated.
- The data is from 2016 to 2018, so findings describe that period.

## Possible next steps

- Forecast monthly revenue.
- Analyse review comments with text analysis to find the reasons for low scores.
- Add seller-level delivery performance and customer lifetime value.

## About

Built by **[Your Name]** as a portfolio project.
[LinkedIn](https://www.linkedin.com/in/your-profile) · [GitHub](https://github.com/your-username)
