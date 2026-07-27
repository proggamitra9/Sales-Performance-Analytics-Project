-- New table create
CREATE TABLE sales_data (
    Row_ID INTEGER PRIMARY KEY,
    Order_ID VARCHAR(50),
    OrderDate DATE,
    ShipDate DATE,
    Ship_Mode VARCHAR(50),
    Customer_ID VARCHAR(50),
    Customer_Name VARCHAR(100),
    Segment VARCHAR(50),
    Country VARCHAR(50),
    City VARCHAR(100),
    State VARCHAR(50),
    Postal_Code INTEGER,
    Region VARCHAR(50),
    Retail_Sales_People VARCHAR(100),
    Product_ID VARCHAR(50),
    Category VARCHAR(50),
    Sub_Category VARCHAR(50),
    Product_Name VARCHAR(200),
    Returned VARCHAR(20),
    Sales DECIMAL(10,2),
    Quantity INTEGER,
    Discount DECIMAL(5,2),
    Profit DECIMAL(10,2),
    Order_Year INTEGER,
    Order_Month INTEGER,
    Order_Day INTEGER,
    Order_Month_Name VARCHAR(20),
    Order_Quarter INTEGER,
    Shipping_Days INTEGER,
    Profit_Margin DECIMAL(10,2),
    Discount_Category VARCHAR(30),
    Profit_Category VARCHAR(20)
);

-- Index create
CREATE INDEX idx_sales_order_date ON sales_data(OrderDate);
CREATE INDEX idx_sales_category ON sales_data(Category);
CREATE INDEX idx_sales_region ON sales_data(Region);
CREATE INDEX idx_sales_customer ON sales_data(Customer_ID);
CREATE INDEX idx_sales_product ON sales_data(Product_ID);
CREATE INDEX idx_sales_year ON sales_data(Order_Year);
CREATE INDEX idx_sales_month ON sales_data(Order_Month);

-- Table structure
SELECT column_name, data_type 
FROM information_schema.columns 
WHERE table_name = 'sales_data'
ORDER BY ordinal_position;

-- 📊 EXECUTIVE DASHBOARD
SELECT 
    '📊 Total Sales' as Metric,
    TO_CHAR(SUM(Sales), 'FM$999,999,999.00') as Value
FROM sales_data
UNION ALL
SELECT 
    '💰 Total Profit',
    TO_CHAR(SUM(Profit), 'FM$999,999,999.00')
FROM sales_data
UNION ALL
SELECT 
    '📦 Total Orders',
    TO_CHAR(COUNT(DISTINCT Order_ID), 'FM999,999')
FROM sales_data
UNION ALL
SELECT 
    '👥 Total Customers',
    TO_CHAR(COUNT(DISTINCT Customer_ID), 'FM999,999')
FROM sales_data
UNION ALL
SELECT 
    '📈 Profit Margin (%)',
    TO_CHAR((SUM(Profit)/NULLIF(SUM(Sales),0))*100, 'FM999.99') || '%'
FROM sales_data
UNION ALL
SELECT 
    '🚚 Avg Shipping (Days)',
    TO_CHAR(AVG(Shipping_Days), 'FM999.9')
FROM sales_data
UNION ALL
SELECT 
    '🏆 Best Category',
    (SELECT Category FROM sales_data 
     GROUP BY Category ORDER BY SUM(Profit) DESC LIMIT 1)
UNION ALL
SELECT 
    '🌍 Best Region',
    (SELECT Region FROM sales_data 
     GROUP BY Region ORDER BY SUM(Profit) DESC LIMIT 1);

-- 👑 TOP 10 CUSTOMERS BY PROFIT
SELECT 
    Customer_Name,
    Segment,
    COUNT(DISTINCT Order_ID) as Orders,
    '$' || TO_CHAR(SUM(Sales), 'FM999,999') as Total_Sales,
    '$' || TO_CHAR(SUM(Profit), 'FM999,999') as Total_Profit,
    TO_CHAR((SUM(Profit)/NULLIF(SUM(Sales),0)*100), 'FM999.99') || '%' as Margin,
    CASE 
        WHEN COUNT(DISTINCT Order_ID) >= 10 THEN '⭐ VIP'
        WHEN COUNT(DISTINCT Order_ID) >= 5 THEN '🥇 Regular'
        ELSE '🥈 Occasional'
    END as Customer_Tier,
    RANK() OVER (ORDER BY SUM(Profit) DESC) as Rank
FROM sales_data
GROUP BY Customer_Name, Segment
ORDER BY SUM(Profit) DESC
LIMIT 10;


-- 📈 MONTHLY TREND WITH GROWTH % (FIXED)
WITH MonthlyData AS (
    SELECT 
        Order_Year,
        Order_Month,
        Order_Month_Name,
        ROUND(SUM(Sales)::numeric, 0) as Monthly_Sales,
        ROUND(SUM(Profit)::numeric, 0) as Monthly_Profit,
        COUNT(DISTINCT Order_ID) as Order_Count
    FROM sales_data
    GROUP BY Order_Year, Order_Month, Order_Month_Name
),
GrowthCalc AS (
    SELECT 
        Order_Year,
        Order_Month,
        Order_Month_Name,
        Monthly_Sales,
        Monthly_Profit,
        Order_Count,
        LAG(Monthly_Sales) OVER (ORDER BY Order_Year, Order_Month) as Prev_Sales,
        LAG(Monthly_Profit) OVER (ORDER BY Order_Year, Order_Month) as Prev_Profit,
        LAG(Order_Count) OVER (ORDER BY Order_Year, Order_Month) as Prev_Orders
    FROM MonthlyData
)
SELECT 
    Order_Year || ' ' || Order_Month_Name as Month,
    '$' || TO_CHAR(Monthly_Sales, 'FM999,999') as Sales,
    '$' || TO_CHAR(Monthly_Profit, 'FM999,999') as Profit,
    Order_Count,
    CASE 
        WHEN Prev_Sales IS NULL THEN 'N/A'
        WHEN Monthly_Sales > Prev_Sales THEN '📈 +' || TO_CHAR(((Monthly_Sales - Prev_Sales)/Prev_Sales*100), 'FM999.0') || '%'
        ELSE '📉 ' || TO_CHAR(((Monthly_Sales - Prev_Sales)/Prev_Sales*100), 'FM999.0') || '%'
    END as Sales_Growth,
    CASE 
        WHEN Prev_Profit IS NULL THEN 'N/A'
        WHEN Monthly_Profit > Prev_Profit THEN '📈 +' || TO_CHAR(((Monthly_Profit - Prev_Profit)/Prev_Profit*100), 'FM999.0') || '%'
        ELSE '📉 ' || TO_CHAR(((Monthly_Profit - Prev_Profit)/Prev_Profit*100), 'FM999.0') || '%'
    END as Profit_Growth
FROM GrowthCalc
ORDER BY Order_Year DESC, Order_Month DESC
LIMIT 12;