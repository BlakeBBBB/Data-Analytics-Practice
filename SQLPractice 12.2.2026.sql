/*
SQL Practice — December 2, 2026
Topics: CTEs, grouping levels, filters, joins, and counts
*/


/* 1. SalesPractice
Question:
For each product, total the units sold in cities where that product sold
at least 10 units. Only include products with at least 2 qualifying cities.
*/

;WITH SaleProduct AS (
    SELECT
        productname,
        city,
        SUM(quantity) AS UnitsSold
    FROM dbo.SalesPractice
    GROUP BY productname, city
)
SELECT
    productname,
    COUNT(city) AS QualifyingCities,
    SUM(UnitsSold) AS TotalUnitsSold
FROM SaleProduct
WHERE UnitsSold >= 10
GROUP BY productname
HAVING COUNT(city) >= 2;


/* 2. SalesPractice
Question:
For each city, count the products that sold at least 8 units there and
total the units sold across those products. Only include cities with at
least 3 qualifying products.
*/

;WITH CityProduct AS (
    SELECT
        city,
        productname,
        SUM(quantity) AS UnitsSold
    FROM dbo.SalesPractice
    GROUP BY city, productname
)
SELECT
    city,
    COUNT(*) AS NumberOfProducts,
    SUM(UnitsSold) AS TotalUnitsSold
FROM CityProduct
WHERE UnitsSold >= 8
GROUP BY city
HAVING COUNT(*) >= 3;


/* 3. RetailSalesPractice
Question:
For each category, total the revenue from cities where that category
generated at least $2,000. Show the number of qualifying cities, and
only include categories with at least 2 qualifying cities.
*/

;WITH CategoryCityRevenue AS (
    SELECT
        category,
        city,
        SUM(quantity * unitprice) AS Revenue
    FROM dbo.RetailSalesPractice
    GROUP BY category, city
    HAVING SUM(quantity * unitprice) >= 2000
)
SELECT
    category,
    COUNT(*) AS QualifyingCities,
    SUM(Revenue) AS TotalRevenue
FROM CategoryCityRevenue
GROUP BY category
HAVING COUNT(*) >= 2;


/* 4. ProductPractice and SalesPractice
Question:
For every product, including products that have never sold, show its
price, total units sold across cities, average units sold per city where
it sold, and number of cities where it sold.
*/

;WITH ProductCitySales AS (
    SELECT
        s.productname,
        s.city,
        SUM(s.quantity) AS UnitsSold
    FROM dbo.SalesPractice AS s
    GROUP BY s.productname, s.city
)
SELECT
    p.productname,
    p.price,
    COALESCE(SUM(pcs.UnitsSold), 0) AS TotalUnitsSold,
    COALESCE(AVG(pcs.UnitsSold), 0) AS AverageUnitsSoldPerCity,
    COUNT(pcs.city) AS NumberOfCities
FROM dbo.ProductPractice AS p
LEFT JOIN ProductCitySales AS pcs
    ON p.productname = pcs.productname
GROUP BY p.productname, p.price;


/* 5. RetailSalesPractice
Question:
For each category, total the online revenue from cities where that
category earned more online revenue than in-store revenue. Show the
number of qualifying cities, and only include categories with at least
2 qualifying cities.
*/

;WITH CategoryCityChannels AS (
    SELECT
        category,
        city,
        SUM(CASE
                WHEN saleschannel = 'Online'
                THEN quantity * unitprice
                ELSE 0
            END) AS OnlineRevenue,
        SUM(CASE
                WHEN saleschannel = 'In Store'
                THEN quantity * unitprice
                ELSE 0
            END) AS InStoreRevenue
    FROM dbo.RetailSalesPractice
    GROUP BY category, city
)
SELECT
    category,
    COUNT(*) AS QualifyingCities,
    SUM(OnlineRevenue) AS CombinedOnlineRevenue
FROM CategoryCityChannels
WHERE OnlineRevenue > InStoreRevenue
GROUP BY category
HAVING COUNT(*) >= 2;


/* 6. RetailSalesPractice
Question:
Use only individual sales records where quantity is at least 2. For
each sales channel, show the number of cities with qualifying sales and
the average revenue per such city. Only include channels with at least
3 qualifying cities.
*/

;WITH ChannelCityRevenue AS (
    SELECT
        saleschannel,
        city,
        SUM(quantity * unitprice) AS Revenue
    FROM dbo.RetailSalesPractice
    WHERE quantity >= 2
    GROUP BY saleschannel, city
)
SELECT
    saleschannel,
    COUNT(*) AS NumberOfCities,
    AVG(Revenue) AS AverageRevenuePerCity
FROM ChannelCityRevenue
GROUP BY saleschannel
HAVING COUNT(*) >= 3;


/* 7. ProductPractice and SalesPractice
Question:
For each product that has sold at least once, show its name, listed
price, total units sold, total revenue, and number of cities where it
sold.

Approach A:
First summarize sales by product and city, then join to ProductPractice.
*/

;WITH ProductCitySales AS (
    SELECT
        s.productname,
        s.city,
        SUM(s.quantity) AS UnitsSold
    FROM dbo.SalesPractice AS s
    GROUP BY s.productname, s.city
)
SELECT
    p.productname,
    p.price,
    SUM(pcs.UnitsSold) AS TotalUnitsSold,
    SUM(pcs.UnitsSold * p.price) AS TotalRevenue,
    COUNT(pcs.city) AS NumberOfCities
FROM dbo.ProductPractice AS p
INNER JOIN ProductCitySales AS pcs
    ON p.productname = pcs.productname
GROUP BY p.productname, p.price;


/*
Approach B:
Join the tables inside the CTE, keep the individual sales rows, then
summarize outside the CTE.
*/

;WITH JoinedSales AS (
    SELECT
        s.productname,
        s.city,
        s.quantity,
        p.price,
        s.quantity * p.price AS RowRevenue
    FROM dbo.SalesPractice AS s
    INNER JOIN dbo.ProductPractice AS p
        ON s.productname = p.productname
)
SELECT
    productname,
    price,
    SUM(quantity) AS TotalUnitsSold,
    SUM(RowRevenue) AS TotalRevenue,
    COUNT(DISTINCT city) AS NumberOfCities
FROM JoinedSales
GROUP BY productname, price;


/* 8. Customers and Orders
Question:
For every customer, show their name, number of completed orders, number
of sales channels used for completed orders, and most recent completed
order date. Keep customers with no completed orders in the results.
*/

;WITH CustomerChannelOrders AS (
    SELECT
        c.customerid,
        c.customername,
        o.saleschannel,
        COUNT(o.orderid) AS OrderCount,
        MAX(o.orderdate) AS RecentOrder
    FROM dbo.Customers AS c
    LEFT JOIN dbo.Orders AS o
        ON c.customerid = o.customerid
        AND o.status = 'Completed'
    GROUP BY
        c.customerid,
        c.customername,
        o.saleschannel
)
SELECT
    customerid,
    customername,
    COUNT(saleschannel) AS NumberOfChannels,
    COALESCE(SUM(OrderCount), 0) AS CompletedOrderCount,
    MAX(RecentOrder) AS MostRecentCompletedOrder
FROM CustomerChannelOrders
GROUP BY customerid, customername;


/*
Notes:
- COUNT(*) counts rows, including rows where some columns are NULL.
- COUNT(column) counts only rows where that column is not NULL.
- After a LEFT JOIN, COUNT(right_table.column) can count actual matches
  while ignoring the unmatched row.
- A CTE's GROUP BY defines what one row in that CTE represents.
- A second GROUP BY can combine those CTE rows at a higher level.
*/