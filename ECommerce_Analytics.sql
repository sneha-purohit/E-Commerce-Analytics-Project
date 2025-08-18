-- ==================================================
-- Create database to store sales analytics schema
-- ==================================================
CREATE DATABASE IF NOT EXISTS ecommerceanalytics;

-- Use the created database for all subsequent operations
USE ecommerceanalytics;

-- ==================================================
-- 1. DROP EXISTING TABLES (for a clean re-run)
-- ==================================================
DROP TABLE IF EXISTS FactSales;
DROP TABLE IF EXISTS DimTime;
DROP TABLE IF EXISTS DimProducts;
DROP TABLE IF EXISTS DimCustomers;
DROP TABLE IF EXISTS CleanedSales;
DROP TABLE IF EXISTS RawSalesData;

-- ==================================================
-- 2. CREATE RAW SALES TABLE (Staging Area)
-- ==================================================
CREATE TABLE RawSalesData (
    InvoiceNo VARCHAR(20),
    StockCode VARCHAR(20),
    Description VARCHAR(255),
    Quantity INT,
    InvoiceDate DATETIME,
    UnitPrice DECIMAL(10, 2),
    CustomerID VARCHAR(20),
    Country VARCHAR(100),
    LoadDate DATETIME DEFAULT CURRENT_TIMESTAMP -- Load timestamp
);

-- ==================================================
-- 3. CREATE CLEANED SALES TABLE (Validated data)
-- ==================================================
CREATE TABLE CleanedSales (
    InvoiceNo VARCHAR(20),
    StockCode VARCHAR(20),
    Description VARCHAR(255),
    Quantity INT,
    InvoiceDate DATETIME,
    UnitPrice DECIMAL(10, 2),
    CustomerID VARCHAR(20),
    Country VARCHAR(100)
);

-- ==================================================
-- 4. CREATE DIMENSION TABLES
-- ==================================================

-- Customer dimension
CREATE TABLE DimCustomers (
    CustomerKey INT AUTO_INCREMENT PRIMARY KEY,
    CustomerID VARCHAR(20) UNIQUE,
    FirstPurchaseDate DATETIME
);

-- Product dimension
CREATE TABLE DimProducts (
    ProductKey INT AUTO_INCREMENT PRIMARY KEY,
    StockCode VARCHAR(20) UNIQUE,
    Description VARCHAR(255)
);

-- Time dimension
CREATE TABLE DimTime (
    TimeKey CHAR(8) PRIMARY KEY, -- Format: YYYYMMDD
    FullDate DATE,
    Day INT,
    Month INT,
    Year INT,
    Quarter INT,
    DayOfWeek INT,              -- 1 (Sunday) to 7 (Saturday)
    DayName VARCHAR(10),        -- E.g., 'Monday'
    MonthName VARCHAR(10),      -- E.g., 'January'
    IsWeekend BOOLEAN           -- 1 if Saturday/Sunday, else 0
);

-- ==================================================
-- 5. CREATE FACT TABLE
-- ==================================================
CREATE TABLE FactSales (
    SalesKey INT AUTO_INCREMENT PRIMARY KEY,
    TimeKey CHAR(8),              -- Foreign Key to DimTime
    CustomerKey INT,              -- Foreign Key to DimCustomers
    ProductKey INT,               -- Foreign Key to DimProducts
    Quantity INT,
    UnitPrice DECIMAL(10, 2),
    TotalAmount DECIMAL(15, 2),   -- Quantity * UnitPrice
    Country VARCHAR(100),
    FOREIGN KEY (TimeKey) REFERENCES DimTime(TimeKey),
    FOREIGN KEY (CustomerKey) REFERENCES DimCustomers(CustomerKey),
    FOREIGN KEY (ProductKey) REFERENCES DimProducts(ProductKey)
);

-- ==================================================
-- 6. STORED PROCEDURE TO CLEAN AND TRANSFER DATA
-- ==================================================
DELIMITER $$

CREATE PROCEDURE sp_CleanAndTransferData()
BEGIN
    -- Step 1: Clean raw data and load into CleanedSales
    INSERT INTO CleanedSales (
        InvoiceNo, StockCode, Description, 
        Quantity, InvoiceDate, UnitPrice, 
        CustomerID, Country
    )
    SELECT 
        InvoiceNo,
        UPPER(TRIM(StockCode)),      -- Normalize StockCode
        LEFT(Description, 255),      -- Ensure max length
        Quantity,
        InvoiceDate,
        UnitPrice,
        CustomerID,
        Country
    FROM RawSalesData
    WHERE Quantity > 0 
      AND UnitPrice > 0 
      AND CustomerID IS NOT NULL;

    -- Step 2: Load new customers into DimCustomers
    INSERT INTO DimCustomers (CustomerID, FirstPurchaseDate)
    SELECT cs.CustomerID, MIN(cs.InvoiceDate)
    FROM CleanedSales cs
    LEFT JOIN DimCustomers dc ON cs.CustomerID = dc.CustomerID
    WHERE dc.CustomerID IS NULL
    GROUP BY cs.CustomerID;

    -- Step 3: Load new products into DimProducts
    INSERT INTO DimProducts (StockCode, Description)
    SELECT cs.StockCode, MAX(cs.Description)
    FROM CleanedSales cs
    LEFT JOIN DimProducts dp ON cs.StockCode = dp.StockCode
    WHERE dp.StockCode IS NULL
    GROUP BY cs.StockCode;

    -- Step 4: Populate time dimension
    INSERT INTO DimTime (
        TimeKey, FullDate, Day, Month, Year, Quarter,
        DayOfWeek, DayName, MonthName, IsWeekend
    )
    SELECT DISTINCT 
        DATE_FORMAT(cs.InvoiceDate, '%Y%m%d') AS TimeKey,
        DATE(cs.InvoiceDate),
        DAY(cs.InvoiceDate),
        MONTH(cs.InvoiceDate),
        YEAR(cs.InvoiceDate),
        QUARTER(cs.InvoiceDate),
        DAYOFWEEK(cs.InvoiceDate),
        DAYNAME(cs.InvoiceDate),
        MONTHNAME(cs.InvoiceDate),
        CASE WHEN DAYOFWEEK(cs.InvoiceDate) IN (1,7) THEN 1 ELSE 0 END
    FROM CleanedSales cs
    LEFT JOIN DimTime dt ON DATE_FORMAT(cs.InvoiceDate, '%Y%m%d') = dt.TimeKey
    WHERE dt.TimeKey IS NULL;

    -- Step 5: Load fact table
    INSERT INTO FactSales (
        TimeKey, CustomerKey, ProductKey, 
        Quantity, UnitPrice, TotalAmount, Country
    )
    SELECT 
        DATE_FORMAT(cs.InvoiceDate, '%Y%m%d'),
        dc.CustomerKey,
        dp.ProductKey,
        cs.Quantity,
        cs.UnitPrice,
        cs.Quantity * cs.UnitPrice,
        cs.Country
    FROM CleanedSales cs
    JOIN DimCustomers dc ON cs.CustomerID = dc.CustomerID
    JOIN DimProducts dp ON cs.StockCode = dp.StockCode;
END$$

DELIMITER ;

-- ==================================================
-- 7. VALIDATION & ANALYSIS QUERIES
-- ==================================================

-- Basic data count verification
SELECT 
    (SELECT COUNT(*) FROM RawSalesData) AS rawcount,
    (SELECT COUNT(*) FROM CleanedSales) AS cleanedcount,
    (SELECT COUNT(*) FROM DimCustomers) AS customercount,
    (SELECT COUNT(*) FROM DimProducts) AS productcount,
    (SELECT COUNT(*) FROM FactSales) AS factcount;

-- Check for any missing customer links in FactSales
SELECT COUNT(*) AS MissingCustomerLinks
FROM FactSales fs
LEFT JOIN DimCustomers dc ON fs.CustomerKey = dc.CustomerKey
WHERE dc.CustomerKey IS NULL;

-- Check for any missing product links in FactSales
SELECT COUNT(*) AS MissingProductLinks
FROM FactSales fs
LEFT JOIN DimProducts dp ON fs.ProductKey = dp.ProductKey
WHERE dp.ProductKey IS NULL;

-- Top 10 selling products by revenue
SELECT 
    dp.Description, 
    SUM(fs.Quantity) AS TotalQuantity,
    SUM(fs.TotalAmount) AS TotalRevenue
FROM FactSales fs
JOIN DimProducts dp ON fs.ProductKey = dp.ProductKey
GROUP BY dp.Description
ORDER BY TotalRevenue DESC
LIMIT 10;

-- Monthly sales trend and unique customers
SELECT 
    dt.Year,
    dt.MonthName,
    SUM(fs.TotalAmount) AS MonthlySales,
    COUNT(DISTINCT fs.CustomerKey) AS UniqueCustomers
FROM FactSales fs
JOIN DimTime dt ON fs.TimeKey = dt.TimeKey
GROUP BY dt.Year, dt.MonthName
ORDER BY dt.Year, MIN(dt.Month);

-- Total spent in raw data (before cleaning)
SELECT 
    ROUND(SUM(Quantity * UnitPrice), 2) AS total_spent
FROM RawSalesData;

-- Average total spending per customer
SELECT 
    AVG(CustomerTotal) AS AvgTotalSpent
FROM (
    SELECT 
        fs.CustomerKey,
        SUM(fs.TotalAmount) AS CustomerTotal
    FROM FactSales fs
    GROUP BY fs.CustomerKey
) AS CustomerSpending;

-- Total revenue from FactSales
SELECT 
    SUM(fs.TotalAmount) AS TotalRevenue
FROM FactSales fs;

-- Top customers by quantity purchased
SELECT 
    fs.CustomerKey,                  
    SUM(fs.Quantity) AS TotalQuantity
FROM FactSales fs
GROUP BY fs.CustomerKey
ORDER BY TotalQuantity DESC;

-- Top 10 customers by spending
SELECT 
    fs.CustomerKey,
    SUM(fs.TotalAmount) AS TotalSpent
FROM FactSales fs
GROUP BY fs.CustomerKey
ORDER BY TotalSpent DESC
LIMIT 10;
