USE HospitalDW;
GO

DECLARE @RunId UNIQUEIDENTIFIER = (SELECT TOP 1 RunId FROM dbo.etl_LoadAudit ORDER BY AuditId DESC);

SELECT SourceTable, RowsExtracted, RowsLoaded, RowsRejected, [Status], StartedAt, FinishedAt
FROM dbo.etl_LoadAudit
WHERE RunId = @RunId
ORDER BY AuditId;

SELECT SourceTable, ReasonCode, COUNT(*) AS RejectedRows
FROM dbo.etl_RejectedRows
WHERE RunId = @RunId
GROUP BY SourceTable, ReasonCode;

SELECT N'Patients' AS TableName, (SELECT COUNT(*) FROM dbo.stg_patients) AS StagingRows,
       (SELECT COUNT(*) FROM dw.DimPatient WHERE PatientKey <> 0) AS FinalRows
UNION ALL SELECT N'Payers', (SELECT COUNT(*) FROM dbo.stg_payers),
       (SELECT COUNT(*) FROM dw.DimPayer WHERE PayerKey <> 0)
UNION ALL SELECT N'Organizations', (SELECT COUNT(*) FROM dbo.stg_organizations),
       (SELECT COUNT(*) FROM dw.DimOrganization WHERE OrganizationKey <> 0)
UNION ALL SELECT N'Encounters', (SELECT COUNT(*) FROM dbo.stg_encounters),
       (SELECT COUNT(*) FROM dw.FactEncounter)
UNION ALL SELECT N'Procedures', (SELECT COUNT(*) FROM dbo.stg_procedures),
       (SELECT COUNT(*) FROM dw.FactProcedure);

SELECT N'Patients' AS TableName, COUNT(*) AS DuplicateRows FROM dbo.vw_load_patients WHERE DupNo > 1
UNION ALL SELECT N'Payers',        COUNT(*) FROM dbo.vw_load_payers        WHERE DupNo > 1
UNION ALL SELECT N'Organizations', COUNT(*) FROM dbo.vw_load_organizations WHERE DupNo > 1
UNION ALL SELECT N'Encounters',    COUNT(*) FROM dbo.vw_load_encounters    WHERE DupNo > 1
UNION ALL SELECT N'Procedures',    COUNT(*) FROM dbo.vw_load_procedures    WHERE DupNo > 1;

SELECT COUNT(*) AS ProceduresOfRejectedEncounters
FROM dbo.vw_load_procedures p
WHERE p.DupNo = 1
  AND NOT EXISTS (SELECT 1 FROM dw.FactEncounter e WHERE e.EncounterID = p.EncounterID);

SELECT COUNT(*) AS DateRows,
       DATEDIFF(DAY, MIN(FullDate), MAX(FullDate)) + 1 AS ExpectedDateRows,
       MIN(FullDate) AS FirstDate, MAX(FullDate) AS LastDate,
       (SELECT MIN(StartDateTime) FROM dw.FactEncounter) AS FirstEncounter,
       (SELECT MAX(StartDateTime) FROM dw.FactEncounter) AS LastEncounter
FROM dw.DimDate;

SELECT COUNT(CASE WHEN ZipCode IS NULL THEN 1 END) AS MissingZip,
       COUNT(CASE WHEN LEN(ZipCode) <> 5 THEN 1 END) AS BadZip,
       COUNT(CASE WHEN FullName LIKE N'%[0-9]%' THEN 1 END) AS NamesWithDigits,
       COUNT(CASE WHEN MaritalStatus = N'Unknown' THEN 1 END) AS UnknownMaritalStatus
FROM dw.DimPatient
WHERE PatientKey <> 0;

SELECT COUNT(CASE WHEN IsAfterDeath = 1 THEN 1 END) AS EncountersAfterDeath
FROM dw.FactEncounter;

SELECT ProcedureCode, COUNT(*) AS Descriptions
FROM dw.DimProcedure
GROUP BY ProcedureCode
HAVING COUNT(*) > 1;

SELECT COUNT(*) AS TotalEncounters,
       COUNT(DISTINCT PatientKey) AS TotalPatients,
       SUM(TotalClaimCost) AS TotalClaimCost,
       SUM(PayerCoverage) AS TotalPayerCoverage,
       SUM(UncoveredCost) AS TotalUncoveredCost,
       CAST(100.0 * SUM(PayerCoverage) / SUM(TotalClaimCost) AS DECIMAL(6,2)) AS PayerCoveragePct,
       COUNT(CASE WHEN PayerCoverage = 0 THEN 1 END) AS UncoveredEncounters,
       AVG(CAST(DurationMinutes AS DECIMAL(18,2))) AS AvgDurationMinutes,
       (SELECT COUNT(*) FROM dw.FactProcedure) AS TotalProcedures,
       (SELECT SUM(BaseCost) FROM dw.FactProcedure) AS TotalProcedureBaseCost
FROM dw.FactEncounter;

SELECT p.PayerName,
       COUNT(*) AS Encounters,
       SUM(f.TotalClaimCost) AS TotalClaimCost,
       SUM(f.UncoveredCost) AS UncoveredCost,
       CAST(100.0 * SUM(f.TotalClaimCost) / SUM(SUM(f.TotalClaimCost)) OVER () AS DECIMAL(6,2)) AS PctOfTotalClaimCost,
       DENSE_RANK() OVER (ORDER BY SUM(f.TotalClaimCost) DESC) AS CostRank
FROM dw.FactEncounter f
JOIN dw.DimPayer p ON p.PayerKey = f.PayerKey
GROUP BY p.PayerName
ORDER BY CostRank;

SELECT d.YearNumber,
       COUNT(*) AS Encounters,
       SUM(f.TotalClaimCost) AS TotalClaimCost,
       LAG(SUM(f.TotalClaimCost)) OVER (ORDER BY d.YearNumber) AS PriorYearClaimCost,
       CAST(100.0 * (SUM(f.TotalClaimCost) - LAG(SUM(f.TotalClaimCost)) OVER (ORDER BY d.YearNumber))
            / LAG(SUM(f.TotalClaimCost)) OVER (ORDER BY d.YearNumber) AS DECIMAL(8,2)) AS YoYGrowthPct
FROM dw.FactEncounter f
JOIN dw.DimDate d ON d.DateKey = f.StartDateKey
GROUP BY d.YearNumber
ORDER BY d.YearNumber;

SELECT c.EncounterClass,
       COUNT(*) AS Encounters,
       SUM(f.TotalClaimCost) AS TotalClaimCost,
       SUM(f.UncoveredCost) AS UncoveredCost,
       AVG(CAST(f.DurationMinutes AS DECIMAL(18,2))) AS AvgDurationMinutes
FROM dw.FactEncounter f
JOIN dw.DimEncounterClass c ON c.EncounterClassKey = f.EncounterClassKey
GROUP BY c.EncounterClass
ORDER BY TotalClaimCost DESC;
GO
