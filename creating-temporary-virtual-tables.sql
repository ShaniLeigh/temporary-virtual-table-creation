--Creating a Temporary Table, USING SELECT WITH INTO. Must use # infront of table name to tell SQL its a temptable
--This is the same basic code for the CTE but I've converted it for a temptable(s).
SELECT 
	[OrderDate],
	[TotalDue],
	OrderMonth = DATEFROMPARTS(Year(OrderDate),MONTH(OrderDate),1), --the 1 is for the first Day of the month.
	OrderRank = ROW_NUMBER() Over(Partition By DATEFROMPARTS(Year(OrderDate),MONTH(OrderDate),1) Order By [TotalDue] Desc)
INTO #VirtualSales
FROM [Sales].[SalesOrderHeader]


SELECT OrderMonth, 
	   Top10Total = SUM(TotalDue) --aggregate function so must use Group By
INTO #VirtualTop10
FROM #VirtualSales
WHERE OrderRank <=10
Group by OrderMonth



SELECT A.OrderMonth,
       A.Top10Total,
	   PreviousTop10Total = B.Top10Total
From #VirtualTop10  A
	LEFT JOIN #VirtualTop10 B
	ON A.OrderMonth = DateAdd(Month,1,B.OrderMonth)

--!!!after this select statement, the virtual tables are gone. You can no longer reference them.
Order By 1

SELECT * FROM #VirtualSales Where OrderRank <= 5;
--the above code will give us an aggregated view and detailed view next to each other.
DROP TABLE #VirtualSales
DROP TABLE #VirtualTop10
--the above code will get rid of the tables befor you exit out. You can do this if you need to reuse the code, with
-- different conditions.
--you should drop your tables after  you use the code; they take up space in memory.

--For a more explicit controll over your tables(you decide the structure). You have more control
--Create the temporary table first with no data in it, and then insert the values/data from our select query into it.

--!!You can use the SELECT and INSERT statement to copy rows from one SQL table to another.

CREATE Table #TempSalesTable
                      (OrderDate date,
                       OrderMonth date,
					   TotalDue money,
					   OrderRank int);
					  
select * from #TempSalesTable;

INSERT INTO #TempSalesTable --INSERT INTO THESE COLUMNS ALL THE VALUES FROM THE SELECT STATEMENT FROM SOH TABLE
(
	OrderDate,
	OrderMonth,
	TotalDue,
	OrderRank
)

SELECT 
	[OrderDate],
	OrderMonth = DATEFROMPARTS(Year(OrderDate),MONTH(OrderDate),1), --the 1 is for the first Day of the month.
	[TotalDue],
	OrderRank = ROW_NUMBER() Over(Partition By DATEFROMPARTS(Year(OrderDate),MONTH(OrderDate),1) Order By [TotalDue] Desc)

FROM [Sales].[SalesOrderHeader]

--if you want to alter the table, drop it, then recreate it with the altered data, it's virtual...
--drop table #TempSalesTable;

--create top 10 table
CREATE TABLE #TempTop10Table
(	 OrderMonth date, 
	 Top10Total money
)

INSERT INTO #TempTop10Table --you don't have to specify columns here, but you should, when creating tables expliciting.
SELECT
 OrderMonth,
 Top10Total = SUM(TotalDue)
FROM #TempSalesTable
WHERE OrderRank <=10
Group by OrderMonth

Select * from  #TempTop10Table

DROP TABLE #TempSalesTable
DROP TABLE #TempTop10Table


--Truncate: For clearing and reusing tables. Clear data but keep structure intact. Reuse table with different data.

--Top 10 Sales plus Purchases Script (since sales and purchases have same fields going to make one table, Orders
--Then we can make one table and plug in Purchase or Sales information. The structure is the same.
--The script below is just using the  Sales information.
CREATE Table #Orders
			 (OrderDate date,
              OrderMonth date,
			  TotalDue money,
			  OrderRank int)

INSERT INTO #Orders
             (OrderDate,
              OrderMonth,
			  TotalDue,
			  OrderRank)
SELECT 
	[OrderDate],
	OrderMonth = DATEFROMPARTS(Year(OrderDate),MONTH(OrderDate),1), --the 1 is for the first Day of the month.
	[TotalDue],
	OrderRank = ROW_NUMBER() Over(Partition By DATEFROMPARTS(Year(OrderDate),MONTH(OrderDate),1) Order By [TotalDue] Desc)
			
FROM [Sales].[SalesOrderHeader];

SELECT * FROM #Orders

CREATE TABLE #Top10Orders  --adding a order type column to distinguish between Sales and Purchasing data.
	(OrderMonth date,
	OrderType varchar(32), --derived column
	Top10Total money)

INSERT INTO #Top10Orders
             (OrderMonth,
			  OrderType,
			  Top10Total)
SELECT
	OrderMonth,
	OrderType = 'Sales',
	Top10Total = SUM(TotalDue)
 

FROM #Orders
WHERE OrderRank <= 10
Group by OrderMonth;

SELECT * FROM #Top10Orders;

/*Modifying Tables- No Select required. Changing data in place. Opportunity to optimize queries; builds layers of logic
upon each other.


*/

CREATE TABLE #SalesOrders
	(
	 SalesOrderID INT,
	 OrderDate DATE,
	 TaxAmt MONEY,
	 Freight MONEY,
	 TotalDue MONEY,
	 TaxFreightPercent FLOAT,
	 TaxFreightBucket VARCHAR(32),
	 OrderAmtBucket VARCHAR(32),
	 OrderCategory VARCHAR(32),
	 OrderSubcategory VARCHAR(32)
	 );
INSERT INTO #SalesOrders
	(
	 SalesOrderID,
	 OrderDate,
	 TaxAmt,
	 Freight,
	 TotalDue,
	 OrderCategory
	 )

SELECT 
	 SalesOrderID,
	 OrderDate,
	 TaxAmt,
	 Freight,
	 TotalDue,
	 OrderCategory = 'Non-holiday Order'
FROM [Sales].[SalesOrderHeader]
WHERE YEAR(OrderDate) = 2013;

SELECT * FROM #SalesOrders
--After this is run, 4 empty columns. Need to populate. Going to use UPDATE to do it.
-- equation for finding the TaxFreight Percent, once that's done; can update table.
SELECT   TaxFreightPercent = (TaxAmt +  Freight)/TotalDue 
FROM #SalesOrders;
--update the table
UPDATE #SalesOrders
SET  TaxFreightPercent = (TaxAmt +  Freight)/TotalDue,
     OrderAmtBucket =
		CASE	
			WHEN TotalDue < 100 THEN 'Small'
			WHEN TotalDue < 1000 THEN 'Medium'
			ELSE 'Large'
		END
--when you need to update a field, based on the value of another field; the update order is crucial
--bucket fields, break down amounts into sizes......

--!!The SET and WHERE clauses are required when using the UPDATE statement
--!!The WHERE clause specifies which record(s) should be deleted. 
--If you omit the WHERE clause, all records in the table will be deleted

UPDATE #SalesOrders
SET 
TaxFreightBucket = 
	CASE	
		WHEN  TaxFreightPercent < 0.1 THEN 'SMALL'
		WHEN  TaxFreightPercent < 0.2 THEN 'MEDIUM'
		ELSE 'LARGE'
	END


UPDATE #SalesOrders
SET 
OrderCategory = 'Holiday'
WHERE DATEPART(Quarter, OrderDate) = 4 --if the quarter of that date is 4, its the 4th quarter of the year.

--building layers of derived logic upon each other; update is the way to  go.

--DELETE command selectively remove data(surgically/criteria)
CREATE TABLE #Sales
	(
		OrderDate DATE,
		OrderMonth Date,
		TotalDue Money,
		OrderRank Int
	)

INSERT INTO #Sales
	(
		OrderDate,
		OrderMonth,
		TotalDue,
		OrderRank
	)
SELECT
		OrderDate,
		OrderMonth = DATEFROMPARTS(YEAR(OrderDate),MONTH(OrderDate),1),
		TotalDue,
		OrderRank = ROW_NUMBER() OVER(PARTITION BY DATEFROMPARTS(YEAR(OrderDate),MONTH(OrderDate),1)
								 ORDER BY TotalDue DESC)
FROM [Sales].[SalesOrderHeader];

DELETE FROM #Sales  --CAN BE VERY DANGEROUS; NOT SUPERIOR TECHNIQUE FOR DATA ANALYST
WHERE OrderRank > 10


SELECT * FROM #Sales
WHERE OrderRank <= 10

DROP TABLE #Sales -- DON'T FORGET; TAKE UP MEMORY

