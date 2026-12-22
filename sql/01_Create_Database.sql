IF DB_ID(N'HospitalDW') IS NULL
    CREATE DATABASE HospitalDW;
GO
USE HospitalDW;
GO
IF SCHEMA_ID(N'dw') IS NULL EXEC (N'CREATE SCHEMA dw');
GO

DROP TABLE IF EXISTS dw.FactProcedure, dw.FactEncounter,
    dw.DimProcedure, dw.DimEncounterClass, dw.DimOrganization, dw.DimPayer, dw.DimPatient, dw.DimDate,
    dbo.stg_patients, dbo.stg_encounters, dbo.stg_procedures, dbo.stg_payers, dbo.stg_organizations,
    dbo.etl_RejectedRows, dbo.etl_LoadAudit;
GO

CREATE TABLE dbo.stg_patients (
    StgRowID BIGINT IDENTITY PRIMARY KEY,
    Id NVARCHAR(200), BIRTHDATE NVARCHAR(200), DEATHDATE NVARCHAR(200), PREFIX NVARCHAR(200),
    [FIRST] NVARCHAR(200), [LAST] NVARCHAR(200), SUFFIX NVARCHAR(200), MAIDEN NVARCHAR(200),
    MARITAL NVARCHAR(200), RACE NVARCHAR(200), ETHNICITY NVARCHAR(200), GENDER NVARCHAR(200),
    BIRTHPLACE NVARCHAR(200), [ADDRESS] NVARCHAR(200), CITY NVARCHAR(200), [STATE] NVARCHAR(200),
    COUNTY NVARCHAR(200), ZIP NVARCHAR(200), LAT NVARCHAR(200), LON NVARCHAR(200)
);

CREATE TABLE dbo.stg_encounters (
    StgRowID BIGINT IDENTITY PRIMARY KEY,
    Id NVARCHAR(200), [START] NVARCHAR(200), [STOP] NVARCHAR(200), PATIENT NVARCHAR(200),
    ORGANIZATION NVARCHAR(200), PAYER NVARCHAR(200), ENCOUNTERCLASS NVARCHAR(200), CODE NVARCHAR(200),
    [DESCRIPTION] NVARCHAR(200), BASE_ENCOUNTER_COST NVARCHAR(200), TOTAL_CLAIM_COST NVARCHAR(200),
    PAYER_COVERAGE NVARCHAR(200), REASONCODE NVARCHAR(200), REASONDESCRIPTION NVARCHAR(200)
);

CREATE TABLE dbo.stg_procedures (
    StgRowID BIGINT IDENTITY PRIMARY KEY,
    [START] NVARCHAR(200), [STOP] NVARCHAR(200), PATIENT NVARCHAR(200), ENCOUNTER NVARCHAR(200),
    CODE NVARCHAR(200), [DESCRIPTION] NVARCHAR(200), BASE_COST NVARCHAR(200),
    REASONCODE NVARCHAR(200), REASONDESCRIPTION NVARCHAR(200)
);

CREATE TABLE dbo.stg_payers (
    StgRowID BIGINT IDENTITY PRIMARY KEY,
    Id NVARCHAR(200), [NAME] NVARCHAR(200), [ADDRESS] NVARCHAR(200), CITY NVARCHAR(200),
    STATE_HEADQUARTERED NVARCHAR(200), ZIP NVARCHAR(200), PHONE NVARCHAR(200)
);

CREATE TABLE dbo.stg_organizations (
    StgRowID BIGINT IDENTITY PRIMARY KEY,
    Id NVARCHAR(200), [NAME] NVARCHAR(200), [ADDRESS] NVARCHAR(200), CITY NVARCHAR(200),
    [STATE] NVARCHAR(200), ZIP NVARCHAR(200), LAT NVARCHAR(200), LON NVARCHAR(200)
);

CREATE INDEX IX_stg_encounters_Id ON dbo.stg_encounters (Id);
CREATE INDEX IX_stg_procedures_Key ON dbo.stg_procedures (ENCOUNTER, CODE, [START]);

CREATE TABLE dbo.etl_RejectedRows (
    RejectedId   BIGINT IDENTITY PRIMARY KEY,
    RunId        UNIQUEIDENTIFIER NOT NULL,
    SourceTable  NVARCHAR(50)     NOT NULL,
    NaturalKey   NVARCHAR(200),
    ReasonCode   NVARCHAR(50)     NOT NULL,
    ReasonDetail NVARCHAR(500),
    Payload      NVARCHAR(MAX),
    RejectedAt   DATETIME2        NOT NULL DEFAULT SYSDATETIME()
);

CREATE TABLE dbo.etl_LoadAudit (
    AuditId       INT IDENTITY PRIMARY KEY,
    RunId         UNIQUEIDENTIFIER NOT NULL,
    SourceTable   NVARCHAR(50)     NOT NULL,
    RowsExtracted INT              NOT NULL,
    RowsLoaded    INT              NOT NULL,
    RowsRejected  INT              NOT NULL,
    StartedAt     DATETIME2        NOT NULL,
    FinishedAt    DATETIME2        NOT NULL,
    [Status]      NVARCHAR(20)     NOT NULL,
    UNIQUE (RunId, SourceTable)
);
GO

CREATE TABLE dw.DimDate (
    DateKey       INT          PRIMARY KEY,
    FullDate      DATE         NOT NULL UNIQUE,
    YearNumber    SMALLINT     NOT NULL,
    QuarterNumber TINYINT      NOT NULL,
    MonthNumber   TINYINT      NOT NULL,
    MonthName     NVARCHAR(20) NOT NULL,
    YearMonth     INT          NOT NULL,
    DayOfMonth    TINYINT      NOT NULL,
    DayName       NVARCHAR(20) NOT NULL,
    DayOfWeekNo   TINYINT      NOT NULL,
    IsWeekend     BIT          NOT NULL
);

CREATE TABLE dw.DimPatient (
    PatientKey    INT IDENTITY(0,1) PRIMARY KEY,
    PatientID     NVARCHAR(50)  NOT NULL UNIQUE,
    FirstName     NVARCHAR(100),
    LastName      NVARCHAR(100),
    FullName      NVARCHAR(201),
    BirthDate     DATE,
    DeathDate     DATE,
    Gender        NVARCHAR(20)  NOT NULL DEFAULT N'Unknown',
    MaritalStatus NVARCHAR(20)  NOT NULL DEFAULT N'Unknown',
    Race          NVARCHAR(50),
    Ethnicity     NVARCHAR(50),
    BirthPlace    NVARCHAR(200),
    City          NVARCHAR(100),
    StateName     NVARCHAR(50),
    County        NVARCHAR(100),
    ZipCode       NVARCHAR(20),
    Latitude      DECIMAL(9,6),
    Longitude     DECIMAL(9,6)
);

CREATE TABLE dw.DimPayer (
    PayerKey          INT IDENTITY(0,1) PRIMARY KEY,
    PayerID           NVARCHAR(50)  NOT NULL UNIQUE,
    PayerName         NVARCHAR(100) NOT NULL,
    City              NVARCHAR(100),
    StateHeadquarters NVARCHAR(50),
    ZipCode           NVARCHAR(20),
    Phone             NVARCHAR(50)
);

CREATE TABLE dw.DimOrganization (
    OrganizationKey  INT IDENTITY(0,1) PRIMARY KEY,
    OrganizationID   NVARCHAR(50)  NOT NULL UNIQUE,
    OrganizationName NVARCHAR(200) NOT NULL,
    City             NVARCHAR(100),
    StateCode        NVARCHAR(50),
    ZipCode          NVARCHAR(20)
);

CREATE TABLE dw.DimEncounterClass (
    EncounterClassKey INT IDENTITY(0,1) PRIMARY KEY,
    EncounterClass    NVARCHAR(50) NOT NULL UNIQUE
);

CREATE TABLE dw.DimProcedure (
    ProcedureKey         INT IDENTITY(0,1) PRIMARY KEY,
    ProcedureCode        NVARCHAR(20)  NOT NULL,
    ProcedureDescription NVARCHAR(200) NOT NULL,
    UNIQUE (ProcedureCode, ProcedureDescription)
);
GO

CREATE TABLE dw.FactEncounter (
    EncounterKey         INT IDENTITY PRIMARY KEY,
    EncounterID          NVARCHAR(50)  NOT NULL UNIQUE,
    StartDateKey         INT           NOT NULL REFERENCES dw.DimDate (DateKey),
    PatientKey           INT           NOT NULL REFERENCES dw.DimPatient (PatientKey),
    PayerKey             INT           NOT NULL REFERENCES dw.DimPayer (PayerKey),
    OrganizationKey      INT           NOT NULL REFERENCES dw.DimOrganization (OrganizationKey),
    EncounterClassKey    INT           NOT NULL REFERENCES dw.DimEncounterClass (EncounterClassKey),
    StartDateTime        DATETIME2(0)  NOT NULL,
    StopDateTime         DATETIME2(0)  NOT NULL,
    DurationMinutes      INT           NOT NULL,
    EncounterCode        NVARCHAR(20),
    EncounterDescription NVARCHAR(200),
    ReasonCode           NVARCHAR(20),
    ReasonDescription    NVARCHAR(200),
    BaseEncounterCost    DECIMAL(12,2) NOT NULL,
    TotalClaimCost       DECIMAL(12,2) NOT NULL,
    PayerCoverage        DECIMAL(12,2) NOT NULL,
    UncoveredCost        DECIMAL(12,2) NOT NULL,
    IsAfterDeath         BIT           NOT NULL,
    CONSTRAINT CK_FactEncounter_Time  CHECK (StopDateTime >= StartDateTime AND DurationMinutes >= 0),
    CONSTRAINT CK_FactEncounter_Costs CHECK (BaseEncounterCost >= 0 AND PayerCoverage >= 0
                                             AND TotalClaimCost >= BaseEncounterCost
                                             AND PayerCoverage <= TotalClaimCost
                                             AND UncoveredCost = TotalClaimCost - PayerCoverage)
);

CREATE TABLE dw.FactProcedure (
    ProcedureEventKey INT IDENTITY PRIMARY KEY,
    EncounterID       NVARCHAR(50)  NOT NULL,
    ProcedureKey      INT           NOT NULL REFERENCES dw.DimProcedure (ProcedureKey),
    StartDateKey      INT           NOT NULL REFERENCES dw.DimDate (DateKey),
    PatientKey        INT           NOT NULL REFERENCES dw.DimPatient (PatientKey),
    PayerKey          INT           NOT NULL REFERENCES dw.DimPayer (PayerKey),
    OrganizationKey   INT           NOT NULL REFERENCES dw.DimOrganization (OrganizationKey),
    EncounterClassKey INT           NOT NULL REFERENCES dw.DimEncounterClass (EncounterClassKey),
    StartDateTime     DATETIME2(0)  NOT NULL,
    StopDateTime      DATETIME2(0)  NOT NULL,
    DurationMinutes   INT           NOT NULL,
    BaseCost          DECIMAL(12,2) NOT NULL,
    ReasonCode        NVARCHAR(20),
    ReasonDescription NVARCHAR(200),
    UNIQUE (EncounterID, ProcedureKey, StartDateTime),
    CONSTRAINT CK_FactProcedure_Values CHECK (StopDateTime >= StartDateTime AND DurationMinutes >= 0 AND BaseCost >= 0)
);
GO

INSERT dw.DimPatient (PatientID, FullName) VALUES (N'UNKNOWN', N'Unknown');
INSERT dw.DimPayer (PayerID, PayerName) VALUES (N'UNKNOWN', N'Unknown');
INSERT dw.DimOrganization (OrganizationID, OrganizationName) VALUES (N'UNKNOWN', N'Unknown');
INSERT dw.DimEncounterClass (EncounterClass) VALUES (N'Unknown');
INSERT dw.DimProcedure (ProcedureCode, ProcedureDescription) VALUES (N'UNKNOWN', N'Unknown');
GO

SET LANGUAGE us_english;
WITH Dates AS (
    SELECT CAST('20110101' AS DATE) AS d
    UNION ALL
    SELECT DATEADD(DAY, 1, d) FROM Dates WHERE d < '20221231'
)
INSERT dw.DimDate
SELECT CONVERT(INT, CONVERT(CHAR(8), d, 112)), d, YEAR(d), DATEPART(QUARTER, d), MONTH(d),
       DATENAME(MONTH, d), YEAR(d) * 100 + MONTH(d), DAY(d), DATENAME(WEEKDAY, d),
       DATEDIFF(DAY, '19000101', d) % 7 + 1,
       CASE WHEN DATEDIFF(DAY, '19000101', d) % 7 >= 5 THEN 1 ELSE 0 END
FROM Dates
OPTION (MAXRECURSION 0);
GO

CREATE OR ALTER VIEW dbo.vw_load_patients AS
SELECT StgRowID,
       CAST(NULLIF(TRIM(Id), N'') AS NVARCHAR(50)) AS PatientID,
       CAST(NULLIF(TRIM(BIRTHDATE), N'') AS NVARCHAR(30)) AS BirthDateText,
       CAST(NULLIF(TRIM(DEATHDATE), N'') AS NVARCHAR(30)) AS DeathDateText,
       CAST(NULLIF(TRIM(REPLACE(TRANSLATE([FIRST], N'0123456789', N'##########'), N'#', N'')), N'') AS NVARCHAR(100)) AS FirstName,
       CAST(NULLIF(TRIM(REPLACE(TRANSLATE([LAST], N'0123456789', N'##########'), N'#', N'')), N'') AS NVARCHAR(100)) AS LastName,
       CAST(NULLIF(TRIM(GENDER), N'') AS NVARCHAR(20)) AS Gender,
       CAST(NULLIF(TRIM(MARITAL), N'') AS NVARCHAR(20)) AS MaritalStatus,
       CAST(NULLIF(TRIM(RACE), N'') AS NVARCHAR(50)) AS Race,
       CAST(NULLIF(TRIM(ETHNICITY), N'') AS NVARCHAR(50)) AS Ethnicity,
       CAST(NULLIF(TRIM(BIRTHPLACE), N'') AS NVARCHAR(200)) AS BirthPlace,
       CAST(NULLIF(TRIM(CITY), N'') AS NVARCHAR(100)) AS City,
       CAST(NULLIF(TRIM([STATE]), N'') AS NVARCHAR(50)) AS StateName,
       CAST(NULLIF(TRIM(COUNTY), N'') AS NVARCHAR(100)) AS County,
       CAST(RIGHT(N'00000' + NULLIF(TRIM(ZIP), N''), 5) AS NVARCHAR(20)) AS ZipCode,
       CAST(NULLIF(TRIM(LAT), N'') AS NVARCHAR(30)) AS LatitudeText,
       CAST(NULLIF(TRIM(LON), N'') AS NVARCHAR(30)) AS LongitudeText,
       CAST(ROW_NUMBER() OVER (PARTITION BY Id ORDER BY StgRowID) AS INT) AS DupNo
FROM dbo.stg_patients;
GO

CREATE OR ALTER VIEW dbo.vw_load_payers AS
SELECT StgRowID,
       CAST(NULLIF(TRIM(Id), N'') AS NVARCHAR(50)) AS PayerID,
       CAST(NULLIF(TRIM([NAME]), N'') AS NVARCHAR(100)) AS PayerName,
       CAST(NULLIF(TRIM(CITY), N'') AS NVARCHAR(100)) AS City,
       CAST(NULLIF(TRIM(STATE_HEADQUARTERED), N'') AS NVARCHAR(50)) AS StateHeadquarters,
       CAST(NULLIF(TRIM(ZIP), N'') AS NVARCHAR(20)) AS ZipCode,
       CAST(NULLIF(TRIM(PHONE), N'') AS NVARCHAR(50)) AS Phone,
       CAST(ROW_NUMBER() OVER (PARTITION BY Id ORDER BY StgRowID) AS INT) AS DupNo
FROM dbo.stg_payers;
GO

CREATE OR ALTER VIEW dbo.vw_load_organizations AS
SELECT StgRowID,
       CAST(NULLIF(TRIM(Id), N'') AS NVARCHAR(50)) AS OrganizationID,
       CAST(NULLIF(TRIM([NAME]), N'') AS NVARCHAR(200)) AS OrganizationName,
       CAST(NULLIF(TRIM(CITY), N'') AS NVARCHAR(100)) AS City,
       CAST(NULLIF(TRIM([STATE]), N'') AS NVARCHAR(50)) AS StateCode,
       CAST(NULLIF(TRIM(ZIP), N'') AS NVARCHAR(20)) AS ZipCode,
       CAST(ROW_NUMBER() OVER (PARTITION BY Id ORDER BY StgRowID) AS INT) AS DupNo
FROM dbo.stg_organizations;
GO

CREATE OR ALTER VIEW dbo.vw_load_encounters AS
SELECT StgRowID,
       CAST(NULLIF(TRIM(Id), N'') AS NVARCHAR(50)) AS EncounterID,
       CAST(NULLIF(REPLACE(REPLACE(TRIM([START]), N'T', N' '), N'Z', N''), N'') AS NVARCHAR(30)) AS StartText,
       CAST(NULLIF(REPLACE(REPLACE(TRIM([STOP]), N'T', N' '), N'Z', N''), N'') AS NVARCHAR(30)) AS StopText,
       CAST(NULLIF(TRIM(PATIENT), N'') AS NVARCHAR(50)) AS PatientID,
       CAST(NULLIF(TRIM(ORGANIZATION), N'') AS NVARCHAR(50)) AS OrganizationID,
       CAST(NULLIF(TRIM(PAYER), N'') AS NVARCHAR(50)) AS PayerID,
       CAST(LOWER(NULLIF(TRIM(ENCOUNTERCLASS), N'')) AS NVARCHAR(50)) AS EncounterClass,
       CAST(NULLIF(TRIM(CODE), N'') AS NVARCHAR(20)) AS EncounterCode,
       CAST(NULLIF(TRIM([DESCRIPTION]), N'') AS NVARCHAR(200)) AS EncounterDescription,
       CAST(NULLIF(TRIM(BASE_ENCOUNTER_COST), N'') AS NVARCHAR(30)) AS BaseEncounterCostText,
       CAST(NULLIF(TRIM(TOTAL_CLAIM_COST), N'') AS NVARCHAR(30)) AS TotalClaimCostText,
       CAST(NULLIF(TRIM(PAYER_COVERAGE), N'') AS NVARCHAR(30)) AS PayerCoverageText,
       CAST(NULLIF(TRIM(REASONCODE), N'') AS NVARCHAR(20)) AS ReasonCode,
       CAST(NULLIF(TRIM(REASONDESCRIPTION), N'') AS NVARCHAR(200)) AS ReasonDescription,
       CAST(ROW_NUMBER() OVER (PARTITION BY Id ORDER BY StgRowID) AS INT) AS DupNo
FROM dbo.stg_encounters;
GO

CREATE OR ALTER VIEW dbo.vw_load_procedures AS
SELECT s.StgRowID,
       CAST(NULLIF(TRIM(ENCOUNTER), N'') AS NVARCHAR(50)) AS EncounterID,
       CAST(NULLIF(TRIM(PATIENT), N'') AS NVARCHAR(50)) AS PatientID,
       CAST(NULLIF(REPLACE(REPLACE(TRIM([START]), N'T', N' '), N'Z', N''), N'') AS NVARCHAR(30)) AS StartText,
       CAST(NULLIF(REPLACE(REPLACE(TRIM([STOP]), N'T', N' '), N'Z', N''), N'') AS NVARCHAR(30)) AS StopText,
       CAST(NULLIF(TRIM(CODE), N'') AS NVARCHAR(20)) AS ProcedureCode,
       CAST(NULLIF(TRIM(REPLACE([DESCRIPTION], N'(procedure)', N'')), N'') AS NVARCHAR(200)) AS ProcedureDescription,
       CAST(NULLIF(TRIM(BASE_COST), N'') AS NVARCHAR(30)) AS BaseCostText,
       CAST(NULLIF(TRIM(REASONCODE), N'') AS NVARCHAR(20)) AS ReasonCode,
       CAST(NULLIF(TRIM(REASONDESCRIPTION), N'') AS NVARCHAR(200)) AS ReasonDescription,
       d.DupNo
FROM dbo.stg_procedures s
JOIN (SELECT StgRowID, CAST(ROW_NUMBER() OVER (PARTITION BY ENCOUNTER, CODE, [START] ORDER BY StgRowID) AS INT) AS DupNo
      FROM dbo.stg_procedures) d ON d.StgRowID = s.StgRowID;
GO

CREATE OR ALTER VIEW dbo.vw_load_encounter_classes AS
SELECT DISTINCT EncounterClass
FROM dbo.vw_load_encounters
WHERE EncounterClass IS NOT NULL;
GO

CREATE OR ALTER VIEW dbo.vw_load_procedure_types AS
SELECT DISTINCT ProcedureCode, ProcedureDescription
FROM dbo.vw_load_procedures
WHERE ProcedureCode IS NOT NULL AND ProcedureDescription IS NOT NULL;
GO
