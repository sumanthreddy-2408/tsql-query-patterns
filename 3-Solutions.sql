
-- SWITCH TO DARSHILDB
USE DarshilDB;

-- PATTERN-1 [Deduplication]
WITH RankedCustomers AS (
	SELECT 
		CustomerId,
		Email,
		[Name],
		Phone,
		UpdatedAt,
		ROW_NUMBER() OVER(PARTITION BY Email ORDER BY UpdatedAt DESC, CustomerId ASC) AS RowNum 
	FROM [dbo].[P1_Customers] 
)
SELECT 
	CustomerId,
	Email,
	[Name],
	Phone,
	UpdatedAt,
	(
		CASE 
			WHEN Email IS NULL OR RowNum = 1 THEN 0
			ELSE 1
		END 
	) AS IsDuplicate 
FROM RankedCustomers 
ORDER BY CustomerId ASC 
;

-- PATTERN-2 [Running Totals]
SELECT 
	Gender,
	[Day],
	SUM(ScorePoints) OVER(PARTITION BY Gender ORDER BY [Day] ASC, PlayerName ASC ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS Total 
FROM [dbo].[P2_Scores]
ORDER BY Gender ASC, [Day] ASC, PlayerName ASC 
;

-- PATTERN-3 [MoM and YoY Growth]
WITH YearlyHosts AS (
	SELECT
		SignupYear,
		COUNT(HostId) AS NewHosts
	FROM (
		SELECT 
			*,
			YEAR(SignupDate) AS SignupYear
		FROM [dbo].[P3_Hosts]
	) T 
	GROUP BY SignupYear
)
SELECT
	*,
	CAST((((NewHosts-PrevYearHosts)*100.0)/NULLIF(PrevYearHosts,0)) AS DECIMAL(38,2)) AS GrowthPCT 
FROM (
	SELECT 
		*,
		LAG(NewHosts) OVER(ORDER BY SignupYear ASC) AS PrevYearHosts 
	FROM YearlyHosts
) T
ORDER BY SignupYear ASC 
;

-- PATTERN-4 [Gaps and Islands]
WITH LoginsDeDupe AS (
	SELECT DISTINCT 
		UserId,
		LoginDate 
	FROM [dbo].[P4_Logins] 
)
SELECT 
	UserId,
	MIN(LoginDate) AS StreakStart,
	MAX(LoginDate) AS StreakEnd,
	COUNT(*) AS StreakDays 
FROM (
	SELECT 
		*,
		DATEADD(DAY,-(ROW_NUMBER() OVER(PARTITION BY UserId ORDER BY LoginDate ASC)),LoginDate) AS GroupID  
	FROM LoginsDeDupe 
) T  
GROUP BY UserId, GroupId 
HAVING COUNT(*) >= 3 
ORDER BY UserId ASC, StreakStart ASC 
;

-- PATTERN-5 [Sessionization]
WITH UserSessions AS (
	SELECT 
		*,
		SUM(NewSessionInd) OVER(PARTITION BY UserId ORDER BY EventTimestamp ASC ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS SessionId
	FROM (
		SELECT 
			*,
			(
				CASE 
					WHEN (LAG(EventTimestamp) OVER(PARTITION BY UserId ORDER BY EventTimestamp ASC)) IS NULL OR 
						DATEDIFF(MINUTE, LAG(EventTimestamp) OVER(PARTITION BY UserId ORDER BY EventTimestamp ASC) , EventTimestamp ) > 30 THEN 1 
					ELSE 0
				END 
			) AS NewSessionInd
		FROM [dbo].[P5_Events]
	) T 
) 
SELECT 
	UserId,
	SessionId,
	MIN(EventTimestamp) AS SessionStart,
	MAX(EventTimestamp) AS SessionEnd,
	COUNT(EventId) AS EventCount 
FROM UserSessions 
GROUP BY UserId, SessionId 
ORDER BY UserId ASC, SessionId ASC 
;

-- PATTERN-6 [Funnel Analysis]
WITH UserStats AS (
	SELECT 
		U.UserId,
		COUNT(E.EventId) AS TotalEvents,
		SUM(CASE WHEN E.EventType = 'Purchase' THEN 1 ELSE 0 END) AS TotalPurchaseEvents
	FROM [dbo].[P6_Users] U 
	LEFT JOIN [dbo].[P6_Events] E 
		ON U.UserId = E.UserId 
	GROUP BY U.UserId 
), 
Funnel AS (
	SELECT 
		1 AS FunnelStageOrder,
		'signup' AS FunnelStage,
		COUNT(UserId) AS UsersCount  
	FROM UserStats 

	UNION ALL 

	SELECT 
		2 AS FunnelStageOrder,
		'activate' AS FunnelStage,
		SUM(CASE WHEN TotalEvents >= 1 THEN 1 ELSE 0 END) AS UsersCount 
	FROM UserStats 

	UNION ALL 

	SELECT 
		3 AS FunnelStageOrder,
		'engage' AS FunnelStage,
		SUM(CASE WHEN TotalEvents >= 5 THEN 1 ELSE 0 END) AS UsersCount 
	FROM UserStats 

	UNION ALL 

	SELECT 
		4 AS FunnelStageOrder,
		'convert' AS FunnelStage,
		SUM(CASE WHEN TotalPurchaseEvents >= 1 THEN 1 ELSE 0 END) AS UsersCount 
	FROM UserStats 
)
SELECT 
	FunnelStage,
	UsersCount,
	COALESCE((
		CAST(((CAST(UsersCount AS FLOAT)/LAG(UsersCount) OVER(ORDER BY FunnelStageOrder ASC)) * 100) AS DECIMAL(38,2))
	),0.00) AS ConversionFromPrevious,
	(
		CAST(((CAST(UsersCount AS FLOAT)/FIRST_VALUE(UsersCount) OVER(ORDER BY FunnelStageOrder ASC)) * 100) AS DECIMAL(38,2))
	) AS CummulativeConversion  
FROM Funnel  
ORDER BY FunnelStageOrder ASC 
;

-- PATTERN-7 [Retention Cohorts]
WITH UserCohorts AS (
	SELECT 
		UserId,
		DATETRUNC(MONTH,MIN(TransactionDate)) AS CohortMonth
	FROM [dbo].[P7_Transactions]
	GROUP BY UserId
),
CohortSizes AS (
	SELECT 
		CohortMonth,
		COUNT(UserId) AS CohortSize 
	FROM UserCohorts   
	GROUP BY CohortMonth
),
TransactionsWithCohortDetails AS (
	SELECT 
		T.UserId,
		UC.CohortMonth,
		CS.CohortSize,
		DATETRUNC(MONTH,T.TransactionDate) AS TransactionMonth,
		DATEDIFF(MONTH,UC.CohortMonth,DATETRUNC(MONTH,T.TransactionDate)) AS MonthNumber 
	FROM [dbo].[P7_Transactions] T
	INNER JOIN UserCohorts UC 
		ON T.UserId = UC.UserId 
	INNER JOIN CohortSizes CS 
		ON UC.CohortMonth = CS.CohortMonth
)
SELECT 
	FORMAT(CohortMonth,'yyyy-MM') AS CohortMonth,
	MonthNumber,
	COUNT(DISTINCT UserId) AS ActiveUsers,
	CAST( ( (CAST(COUNT(DISTINCT UserId) AS FLOAT) / MAX(CohortSize) ) * 100 ) AS DECIMAL(38,2) ) AS RetentionRate  
FROM TransactionsWithCohortDetails 
GROUP BY CohortMonth, MonthNumber 
ORDER BY CohortMonth ASC, MonthNumber ASC 
;

-- PATTERN-8 [Top-N per Group]
WITH RankedData AS (
	SELECT 
		*,
		DENSE_RANK() OVER(PARTITION BY Region ORDER BY TotalRevenue DESC) AS RegionRank 
	FROM (
		SELECT 
			Region,
			ProductName,
			SUM(Revenue) AS TotalRevenue
		FROM [dbo].[P8_Sales]
		GROUP BY Region, ProductName 
	) T 
)
SELECT * FROM RankedData 
WHERE RegionRank <= 3 
ORDER BY Region ASC, RegionRank ASC, ProductName ASC  
;

-- PATTERN-9 [Pivot & Cross-Tab]
SELECT 
	[Product],
	SUM(CASE WHEN Region = 'NORTH' THEN Amount ELSE 0.00 END) AS North,
	SUM(CASE WHEN Region = 'SOUTH' THEN Amount ELSE 0.00 END) AS South,
	SUM(CASE WHEN Region = 'EAST' THEN Amount ELSE 0.00 END) AS East,
	SUM(CASE WHEN Region = 'WEST' THEN Amount ELSE 0.00 END) AS West
FROM [dbo].[P9_Sales]
GROUP BY [Product]
ORDER BY [Product] ASC
;

-- PATTERN-10 [Self Joins]
SELECT 
	E.[Name] AS EmployeeName,
	M.[Name] AS ManagerName 
FROM [dbo].[P10_Employees] E
INNER JOIN [dbo].[P10_Employees] M 
	ON E.ManagerId = M.EmployeeId
WHERE E.Salary > M.Salary 
ORDER BY E.EmployeeId ASC 
;

-- PATTERN-11 [Hierarchy Traversal]
WITH HierarchyLevels AS (
	--ANCHOR
	SELECT 
		EmployeeId, 
		0 AS EmpLevel 
	FROM [dbo].[P11_Employees] 
	WHERE ManagerId IS NULL 

	UNION ALL 

	--RECURSIVE
	SELECT 
		Emp.EmployeeId,
		HL.EmpLevel + 1 AS EmpLevel
	FROM HierarchyLevels HL 
	INNER JOIN [dbo].[P11_Employees] Emp 
		ON HL.EmployeeId = Emp.ManagerId 
	WHERE HL.EmpLevel < 100
)
SELECT 
	EmployeeId 
FROM HierarchyLevels 
WHERE EmpLevel > 0
ORDER BY EmployeeId ASC 
;

-- PATTERN-12 [Moving Averages]
WITH DailyTotals AS (
	SELECT 
		VisitDate,
		SUM(Amount) AS DailyTotal 
	FROM [dbo].[P12_CustomerVisits] 
	GROUP BY VisitDate 
) 
SELECT 
	VisitDate,
	DailyTotal,
	CAST(AvgAmount AS DECIMAL(38,2)) AS AvgAmount 
FROM (
	SELECT 
		*,
		AVG(CAST(DailyTotal AS DECIMAL(38,2))) OVER(ORDER BY VisitDate ASC ROWS BETWEEN 6 PRECEDING AND CURRENT ROW) AS AvgAmount,
		ROW_NUMBER() OVER(ORDER BY VisitDate ASC) AS RowNum 
	FROM DailyTotals 
) T 
WHERE RowNum >= 7 
ORDER BY VisitDate ASC 
;