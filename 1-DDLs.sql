
-- CREATE A DATABASE CALLED DARSHILDB TO HOLD ALL THE DATASETS
CREATE DATABASE DarshilDB;
GO

-- SWITCH TO DARSHILDB
USE DarshilDB;

-- PATTERN-1 [Deduplication]
CREATE TABLE P1_Customers (
	CustomerId INT,
	Email VARCHAR(100),
	[Name] VARCHAR(50),
	Phone VARCHAR(50),
	UpdatedAt DATE 
)
;

-- PATTERN-2 [Running Totals]
CREATE TABLE P2_Scores (
	[Day] INT,
	Gender VARCHAR(50),
	PlayerName VARCHAR(50),
	ScorePoints INT 
)
;

-- PATTERN-3 [MoM and YoY Growth]
CREATE TABLE P3_Hosts (
	Country VARCHAR(50),
	HostId INT,
	HostName VARCHAR(50),
	SignupDate DATE 
)
;

-- PATTERN-4 [Gaps and Islands]
CREATE TABLE P4_Logins (
	UserId INT,
	LoginId INT,
	LoginDate DATE 
)
;

-- PATTERN-5 [Sessionization]
CREATE TABLE P5_Events (
	EventId INT,
	UserId INT,
	EventType VARCHAR(100),
	EventTimestamp DATETIME2(0) 
);

-- PATTERN-6 [Funnel Analysis]
CREATE TABLE P6_Events (
	EventId VARCHAR(50),
	UserId VARCHAR(50),
	EventType VARCHAR(50),
	EventDate DATE 
);

CREATE TABLE P6_Users (
	UserId VARCHAR(50),
	SignupDate DATE 
)
;

-- PATTERN-7 [Retention Cohorts]
CREATE TABLE P7_Transactions (
	[UserId] INT,
	[TransactionDate] DATE,
	[Amount] FLOAT
);

-- PATTERN-8 [Top-N per Group]
CREATE TABLE P8_Sales (
	SaleId INT,
	Region VARCHAR(100),
	ProductName VARCHAR(100),
	Revenue INT,
	SaleDate DATE 
)
;

-- PATTERN-9 [Pivot & Cross-Tab]
CREATE TABLE P9_Sales (
	[SaleId] INT,
	[Product] VARCHAR(100),
	[Region] VARCHAR(100),
	[Amount] INT 
)
;

-- PATTERN-10 [Self Joins]
CREATE TABLE P10_Employees (
	EmployeeId INT,
	ManagerId INT,
	[Name] VARCHAR(50),
	Salary INT 
)
;

-- PATTERN-11 [Hierarchy Traversal]
CREATE TABLE P11_Employees (
	EmployeeId INT,
	ManagerId INT,
	[Name] VARCHAR(50)
)
;

-- PATTERN-12 [Moving Averages]
CREATE TABLE P12_CustomerVisits (
	Amount INT,
	VisitDate DATE,
	CustomerId INT 
);