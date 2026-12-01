/*
SQL CTE Practice — December 1, 2026

Topics:
- Choosing the grain (what one row represents)
- Aggregating in two stages
- WHERE vs. HAVING
- COUNT(*) vs. COUNT(column)
- LEFT JOIN and COALESCE
- Conditional aggregation
- CTEs vs. FROM subqueries

Practice tables:

dbo.ProductPractice
    ProductName, Price

dbo.SalesPractice
    City, ProductName, Quantity

dbo.RetailSalesPractice
    City, Category, SalesChannel, Quantity, UnitPrice

dbo.Orders
    CustomerID, OrderID, OrderDate, Status, SalesChannel

dbo.Customers
    CustomerID, CustomerName
*/


/* ================================================================
1. Average units sold per city for every product

Question:
For every product, show total units sold and average units sold per city.
Include products that have never sold.

Grain:
- CTE: one row per product and city.
- Final query: one row per product.
================================================================ */

WITH ProdCity AS (
    SELECT
        s.ProductName,
        s.City,
        SUM(s.Quantity) AS CityUnits
    FROM dbo.SalesPractice AS s
    GROUP BY s.ProductName, s.City
)
SELECT
    p.ProductName,
    COALESCE(SUM(pc.CityUnits), 0) AS TotalUnitsSold,
    AVG(pc.CityUnits) AS AvgUnitsPerCity
FROM dbo.ProductPractice AS p
LEFT JOIN ProdCity AS pc
    ON p.ProductName = pc.ProductName
GROUP BY p.ProductName;

-- AVG is NULL for a product with no sales because it has no selling cities.
-- That is different from an average of zero.


/* ================================================================
2. Total units sold and number of cities for every product

The CTE is still one row per product-city pair.
Because it has one row per selling city, COUNT(pc.City) counts the cities.
For products with no sales, SUM is NULL and COUNT(pc.City) is 0.
================================================================ */

WITH ProdCity AS (
    SELECT
        s.ProductName,
        s.City,
        SUM(s.Quantity) AS CityUnits
    FROM dbo.SalesPractice AS s
    GROUP BY s.ProductName, s.City
)
SELECT
    p.ProductName,
    COALESCE(SUM(pc.CityUnits), 0) AS TotalUnitsSold,
    COUNT(pc.City) AS CitiesSold
FROM dbo.ProductPractice AS p
LEFT JOIN ProdCity AS pc
    ON p.ProductName = pc.ProductName
GROUP BY p.ProductName;

-- COUNT(*) would count the NULL-extended row for an unsold product.
-- COUNT(pc.City) ignores that NULL, so the product has 0 cities.


/* ================================================================
3. Average revenue per city for each category; keep categories sold
   in at least three cities

Question:
For each category, show average revenue per city. Include only categories
sold in at least three cities.

Grain:
- CTE: one row per category-city pair, with city revenue.
- Final query: one row per category.
================================================================ */

WITH AvgCTE AS (
    SELECT
        Category,
        City,
        SUM(Quantity * UnitPrice) AS Revenue
    FROM dbo.RetailSalesPractice
    GROUP BY Category, City
)
SELECT
    Category,
    COUNT(*) AS Cities,
    AVG(Revenue) AS AvgRevenuePerCity
FROM AvgCTE
GROUP BY Category
HAVING COUNT(*) >= 3;

-- COUNT(*) counts category-city summary rows here.
-- HAVING filters the grouped category results.


/* ================================================================
4. Total category revenue from cities whose category-city revenue
   is greater than $5,000

Question:
Calculate revenue per category and city. Keep only city totals above $5,000,
then add those qualifying city totals by category.
================================================================ */

WITH BigCity AS (
    SELECT
        Category,
        City,
        SUM(Quantity * UnitPrice) AS Revenue
    FROM dbo.RetailSalesPractice
    GROUP BY Category, City
)
SELECT
    Category,
    SUM(Revenue) AS RevenueFromCitiesOver5000
FROM BigCity
WHERE Revenue > 5000
GROUP BY Category;

-- WHERE filters individual category-city totals before the final SUM.
-- This is different from HAVING SUM(Revenue) > 5000, which checks whether
-- the combined category revenue is above $5,000.


/* ================================================================
5. Sales channel summary with two levels of filtering

Question:
For each sales channel, show the total revenue and number of cities that
each made more than $2,000. Also show the highest qualifying city revenue.
Keep only channels whose qualifying-city total exceeds $10,000.

Grain:
- CTE: one row per sales channel-city pair.
- WHERE: keeps qualifying city totals.
- Final query: one row per sales channel.
- HAVING: keeps qualifying channel totals.
================================================================ */

WITH PreciseCTE AS (
    SELECT
        SalesChannel,
        City,
        SUM(Quantity * UnitPrice) AS Revenue
    FROM dbo.RetailSalesPractice
    GROUP BY SalesChannel, City
)
SELECT
    SalesChannel,
    COUNT(*) AS CitiesOver2000,
    MAX(Revenue) AS HighestQualifyingCityRevenue,
    SUM(Revenue) AS TotalRevenue
FROM PreciseCTE
WHERE Revenue > 2000
GROUP BY SalesChannel
HAVING SUM(Revenue) > 10000;

-- WHERE removes city totals at or below $2,000.
-- COUNT(*) counts the remaining channel-city rows.
-- MAX and SUM work on those remaining rows.
-- HAVING filters the final channel totals.


/* ================================================================
6. The same channel query using a FROM subquery instead of a CTE

A CTE and a FROM subquery can express the same intermediate result.
================================================================ */

SELECT
    SalesChannel,
    COUNT(*) AS CitiesOver2000,
    MAX(Revenue) AS HighestQualifyingCityRevenue,
    SUM(Revenue) AS TotalRevenue
FROM (
    SELECT
        SalesChannel,
        City,
        SUM(Quantity * UnitPrice) AS Revenue
    FROM dbo.RetailSalesPractice
    GROUP BY SalesChannel, City
) AS ChannelCityRevenue
WHERE Revenue > 2000
GROUP BY SalesChannel
HAVING SUM(Revenue) > 10000;


/* ================================================================
7. Completed order count and most recent completed order date per customer

Question:
Show every customer, their number of completed orders, and their most recent
completed order date. Include customers with no completed orders.

Grain:
- CTE: one row per customer who has at least one completed order.
- Final result: one row per customer.
================================================================ */

WITH DoubleCTE AS (
    SELECT
        o.CustomerID,
        COUNT(*) AS OrderCount,
        MAX(o.OrderDate) AS RecentOrder
    FROM dbo.Orders AS o
    WHERE o.Status = 'Completed'
    GROUP BY o.CustomerID
)
SELECT
    c.CustomerID,
    c.CustomerName,
    COALESCE(dc.OrderCount, 0) AS CompletedOrderCount,
    dc.RecentOrder AS MostRecentCompletedOrder
FROM dbo.Customers AS c
LEFT JOIN DoubleCTE AS dc
    ON c.CustomerID = dc.CustomerID;

-- The CTE already calculates the count and most recent date.
-- The outer query needs no additional aggregates.
-- Starting from Customers and LEFT JOINing keeps customers with no orders.
-- COALESCE changes their missing order count to 0; their date remains NULL.
-- COUNT(dc.OrderCount) would count matching CTE rows, not the orders in them.


/* ================================================================
8. Completed order counts by channel and customer preference

Question:
Show every customer's total completed orders, Online completed orders,
In Store completed orders, and a preference label.
================================================================ */

WITH TechyCTE AS (
    SELECT
        o.CustomerID,
        COUNT(*) AS TotalCompletedOrders,
        SUM(CASE WHEN o.SalesChannel = 'Online' THEN 1 ELSE 0 END) AS OnlineOrders,
        SUM(CASE WHEN o.SalesChannel = 'In Store' THEN 1 ELSE 0 END) AS InStoreOrders
    FROM dbo.Orders AS o
    WHERE o.Status = 'Completed'
    GROUP BY o.CustomerID
)
SELECT
    c.CustomerID,
    c.CustomerName,
    COALESCE(tc.TotalCompletedOrders, 0) AS TotalCompletedOrders,
    COALESCE(tc.OnlineOrders, 0) AS OnlineOrders,
    COALESCE(tc.InStoreOrders, 0) AS InStoreOrders,
    CASE
        WHEN COALESCE(tc.TotalCompletedOrders, 0) = 0 THEN 'No Orders'
        WHEN tc.OnlineOrders > tc.InStoreOrders THEN 'Online Lead'
        WHEN tc.OnlineOrders < tc.InStoreOrders THEN 'Store Lead'
        ELSE 'Even'
    END AS CustomerPreference
FROM dbo.Customers AS c
LEFT JOIN TechyCTE AS tc
    ON c.CustomerID = tc.CustomerID;

-- COUNT(*) counts order rows in the CTE's input.
-- Each SUM(CASE...) counts orders matching that channel.
-- COALESCE is used in the outer query because customers with no CTE match
-- receive NULL values from the LEFT JOIN.
-- COALESCE is repeated inside CASE because the CASE checks the original CTE
-- value, not the separate displayed output expression.


/* ================================================================
9. Total units sold per product, retaining products with no sales

Question:
Show every product's name, listed price, and total units sold, including
products that do not appear in SalesPractice.
================================================================ */

WITH SaleCTE AS (
    SELECT
        s.ProductName,
        SUM(s.Quantity) AS UnitsSold
    FROM dbo.SalesPractice AS s
    GROUP BY s.ProductName
)
SELECT
    p.ProductName,
    p.Price,
    COALESCE(sc.UnitsSold, 0) AS UnitsSold
FROM dbo.ProductPractice AS p
LEFT JOIN SaleCTE AS sc
    ON p.ProductName = sc.ProductName;

-- ProductPractice lists products and their prices.
-- SalesPractice contains actual sale rows.
-- Starting from ProductPractice and LEFT JOINing keeps unsold products.
-- COALESCE displays 0 units for products with no matching sales row.

