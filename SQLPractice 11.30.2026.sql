/*
SQL Grouping and CTE Practice — November 30, 2026
SQL dialect: SQL Server / T-SQL

Today's focus:
1. Decide what one output row represents (the grain).
2. Group by the columns that define that row.
3. COUNT records/IDs; SUM quantities or dollar amounts.
4. Pre-aggregate detail rows when the final result must retain every parent row.
*/


/* --------------------------------------------------------------------------
   1. Basic grouping: one row per city

   Question: Return each city with total sales revenue.
   Grain: one row per city.
   Answer:
   -------------------------------------------------------------------------- */

SELECT
    City,
    SUM(Quantity * UnitPrice) AS Revenue
FROM dbo.RetailSalesPractice
GROUP BY City;


/* --------------------------------------------------------------------------
   2. Group by multiple columns

   Question: Return total units and revenue for each city-category combination.
   Grain: one row per city and category.
   Answer:
   -------------------------------------------------------------------------- */

SELECT
    City,
    Category,
    SUM(Quantity) AS UnitsSold,
    SUM(Quantity * UnitPrice) AS Revenue
FROM dbo.RetailSalesPractice
GROUP BY City, Category;


/* --------------------------------------------------------------------------
   3. Add another grouping column

   Question: Return units and revenue for each city, category, and sales channel.
   Grain: one row per city-category-channel combination.
   Answer:
   -------------------------------------------------------------------------- */

SELECT
    City,
    Category,
    SalesChannel,
    SUM(Quantity) AS UnitsSold,
    SUM(Quantity * UnitPrice) AS Revenue
FROM dbo.RetailSalesPractice
GROUP BY City, Category, SalesChannel;


/* --------------------------------------------------------------------------
   4. Filter rows before grouping

   Question: Return Online revenue for each category.
   Grain: one row per category. SalesChannel is filtered to one value, so it
   does not need to be in GROUP BY.
   Answer:
   -------------------------------------------------------------------------- */

SELECT
    Category,
    SUM(Quantity * UnitPrice) AS Revenue
FROM dbo.RetailSalesPractice
WHERE SalesChannel = 'Online'
GROUP BY Category;


/* --------------------------------------------------------------------------
   5. Filter groups with HAVING

   Question: Show Online revenue for each city-category combination, keeping
   only groups with revenue above $1,000.
   WHERE filters source rows before grouping. HAVING filters grouped results.
   Answer:
   -------------------------------------------------------------------------- */

SELECT
    City,
    Category,
    SUM(Quantity * UnitPrice) AS Revenue
FROM dbo.RetailSalesPractice
WHERE SalesChannel = 'Online'
GROUP BY City, Category
HAVING SUM(Quantity * UnitPrice) > 1000;