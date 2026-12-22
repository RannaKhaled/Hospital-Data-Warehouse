USE HospitalDW;
GO
SET NOCOUNT ON;
SET XACT_ABORT OFF;

BEGIN TRANSACTION;
BEGIN TRY
    UPDATE dw.FactEncounter SET EncounterID = N'TEST';
    PRINT N'Test 1 FAIL: duplicate encounter IDs were accepted';
END TRY
BEGIN CATCH PRINT N'Test 1 PASS (duplicate encounter ID blocked): ' + ERROR_MESSAGE(); END CATCH;
ROLLBACK;

BEGIN TRANSACTION;
BEGIN TRY
    UPDATE dw.FactEncounter SET PatientKey = -1;
    PRINT N'Test 2 FAIL: a patient key that does not exist was accepted';
END TRY
BEGIN CATCH PRINT N'Test 2 PASS (unknown patient key blocked): ' + ERROR_MESSAGE(); END CATCH;
ROLLBACK;

BEGIN TRANSACTION;
BEGIN TRY
    UPDATE dw.FactEncounter SET StartDateKey = 19990101;
    PRINT N'Test 3 FAIL: a date outside DimDate was accepted';
END TRY
BEGIN CATCH PRINT N'Test 3 PASS (date outside DimDate blocked): ' + ERROR_MESSAGE(); END CATCH;
ROLLBACK;

BEGIN TRANSACTION;
BEGIN TRY
    UPDATE dw.FactEncounter SET StopDateTime = DATEADD(HOUR, -1, StartDateTime);
    PRINT N'Test 4 FAIL: stop time before start time was accepted';
END TRY
BEGIN CATCH PRINT N'Test 4 PASS (stop before start blocked): ' + ERROR_MESSAGE(); END CATCH;
ROLLBACK;

BEGIN TRANSACTION;
BEGIN TRY
    UPDATE dw.FactEncounter SET PayerCoverage = TotalClaimCost + 1;
    PRINT N'Test 5 FAIL: coverage above the claim cost was accepted';
END TRY
BEGIN CATCH PRINT N'Test 5 PASS (coverage above claim blocked): ' + ERROR_MESSAGE(); END CATCH;
ROLLBACK;

BEGIN TRANSACTION;
BEGIN TRY
    UPDATE dw.FactProcedure SET BaseCost = -1;
    PRINT N'Test 6 FAIL: a negative procedure cost was accepted';
END TRY
BEGIN CATCH PRINT N'Test 6 PASS (negative procedure cost blocked): ' + ERROR_MESSAGE(); END CATCH;
ROLLBACK;

BEGIN TRANSACTION;
BEGIN TRY
    UPDATE dw.DimPatient SET PatientID = N'UNKNOWN';
    PRINT N'Test 7 FAIL: duplicate patient IDs were accepted';
END TRY
BEGIN CATCH PRINT N'Test 7 PASS (duplicate patient ID blocked): ' + ERROR_MESSAGE(); END CATCH;
ROLLBACK;
GO
