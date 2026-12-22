USE HospitalDW;
GO

CREATE OR ALTER PROCEDURE dbo.usp_PrepareLoad
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRANSACTION;
        TRUNCATE TABLE dw.FactProcedure;
        TRUNCATE TABLE dw.FactEncounter;

        DELETE FROM dw.DimPatient        WHERE PatientKey <> 0;
        DELETE FROM dw.DimPayer          WHERE PayerKey <> 0;
        DELETE FROM dw.DimOrganization   WHERE OrganizationKey <> 0;
        DELETE FROM dw.DimEncounterClass WHERE EncounterClassKey <> 0;
        DELETE FROM dw.DimProcedure      WHERE ProcedureKey <> 0;

        TRUNCATE TABLE dbo.stg_patients;
        TRUNCATE TABLE dbo.stg_encounters;
        TRUNCATE TABLE dbo.stg_procedures;
        TRUNCATE TABLE dbo.stg_payers;
        TRUNCATE TABLE dbo.stg_organizations;
    COMMIT TRANSACTION;
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_LogTableLoad
    @RunId UNIQUEIDENTIFIER, @SourceTable NVARCHAR(50),
    @RowsExtracted INT, @RowsLoaded INT, @RowsRejected INT,
    @StartedAt DATETIME2
AS
BEGIN
    SET NOCOUNT ON;
    INSERT dbo.etl_LoadAudit (RunId, SourceTable, RowsExtracted, RowsLoaded, RowsRejected, StartedAt, FinishedAt, [Status])
    VALUES (@RunId, @SourceTable, @RowsExtracted, @RowsLoaded, @RowsRejected, @StartedAt, SYSDATETIME(),
            CASE WHEN @RowsExtracted = @RowsLoaded + @RowsRejected THEN N'SUCCESS' ELSE N'FAILED' END);
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_FinishLoad
    @RunId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;

    SELECT N'FactEncounter' AS TableName,
           (SELECT COUNT(*) FROM dbo.stg_encounters) AS StagingRows,
           (SELECT COUNT(*) FROM dw.FactEncounter) AS LoadedRows,
           (SELECT COUNT(*) FROM dbo.etl_RejectedRows WHERE RunId = @RunId AND SourceTable = N'FactEncounter') AS RejectedRows
    INTO #Checks
    UNION ALL
    SELECT N'FactProcedure',
           (SELECT COUNT(*) FROM dbo.stg_procedures),
           (SELECT COUNT(*) FROM dw.FactProcedure),
           (SELECT COUNT(*) FROM dbo.etl_RejectedRows WHERE RunId = @RunId AND SourceTable = N'FactProcedure');

    SELECT * FROM #Checks;

    IF EXISTS (SELECT 1 FROM #Checks WHERE StagingRows <> LoadedRows + RejectedRows)
        THROW 50001, N'Some rows were neither loaded nor rejected.', 1;

    IF EXISTS (SELECT 1 FROM dbo.etl_LoadAudit WHERE RunId = @RunId AND [Status] <> N'SUCCESS')
        THROW 50002, N'An audit row does not balance (extracted <> loaded + rejected).', 1;

    IF EXISTS (SELECT 1 FROM dw.FactProcedure p
               WHERE NOT EXISTS (SELECT 1 FROM dw.FactEncounter e WHERE e.EncounterID = p.EncounterID))
        THROW 50003, N'A procedure was loaded without its encounter.', 1;
END;
GO
