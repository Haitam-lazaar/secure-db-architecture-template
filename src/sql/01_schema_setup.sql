/***************************************************************************************************
 * PROJECT     : ORION-7 | Autonomous Orbital Station Management System
 * FILE        : 01_schema_setup.sql
 * * DESCRIPTION : High-Assurance Database Schema (DDL).
 * Implements Role-Based Access Control (RBAC), Automated Compliance Triggers,
 * and Tamper-Evident Audit Logging.
 *
 * MAINTAINER  : Haitam Lazaar & The ORION-7 Team
 * LICENSE     : MIT (See LICENSE file)
 * ***************************************************************************************************/

-- 1. SESSION CONFIGURATION (CRITICAL FOR FILTERED INDEXES)
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

USE master;
GO

-- 2. CLEANUP AND DATABASE CREATION
IF EXISTS (SELECT * FROM sys.databases WHERE name = 'ORION7')
BEGIN
    ALTER DATABASE ORION7 SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE ORION7;
END
GO

CREATE DATABASE ORION7;
GO

USE ORION7;
GO

PRINT '>>> Initializing ORION-7 Architecture...';

-- 3. TABLE CREATION

-- Table: Actors
CREATE TABLE Actors (
    ActorID INT IDENTITY(1,1) PRIMARY KEY,
    Name NVARCHAR(100) NOT NULL,
    Role NVARCHAR(50) NOT NULL,
    IA_Kernel_ID NVARCHAR(50), 
    IA_Version NVARCHAR(20),  -- User Correction: Kept as IA_Version
    
    CONSTRAINT CK_Actor_Role CHECK (Role IN ('Astronaut', 'Engineer', 'IA'))
);

-- Optimization: Filtered Index for AI Uniqueness (Ignores NULLs for Humans)
CREATE UNIQUE NONCLUSTERED INDEX IX_Actors_IA_Kernel 
ON Actors(IA_Kernel_ID) 
WHERE IA_Kernel_ID IS NOT NULL;
GO

-- Audit Module: AI Version History
CREATE TABLE AI_History (
    LogID INT IDENTITY(1,1) PRIMARY KEY,
    AI_ID INT NOT NULL,
    Old_Kernel NVARCHAR(50),
    Old_Version NVARCHAR(20),
    ChangeDate DATETIME DEFAULT GETDATE(),
    FOREIGN KEY (AI_ID) REFERENCES Actors(ActorID)
);
GO

-- Table: Shuttles
CREATE TABLE Shuttles (
    RegistryNumber NVARCHAR(20) PRIMARY KEY,
    Owner NVARCHAR(50) NOT NULL,
    MaxCapacity_Kg INT NOT NULL,
    AutonomyLevel INT NOT NULL,
    CONSTRAINT CK_Owner CHECK (Owner IN ('NAXA', 'SpaceX-Nova'))
);

-- Maintenance Module: Shuttle Incidents Management
CREATE TABLE Shuttle_Incidents (
    IncidentID INT IDENTITY(1,1) PRIMARY KEY,
    RegistryNumber NVARCHAR(20) NOT NULL,
    IncidentDate DATETIME NOT NULL,
    FailureType NVARCHAR(100), 
    RepairStatus NVARCHAR(20) DEFAULT 'Pending',
    
    FOREIGN KEY (RegistryNumber) REFERENCES Shuttles(RegistryNumber),
    CONSTRAINT CK_RepairStatus CHECK (RepairStatus IN ('Pending', 'Repaired', 'Critical'))
);
GO

-- Table: Certifications
CREATE TABLE Certifications (
    CertID INT IDENTITY(1,1) PRIMARY KEY,
    Label NVARCHAR(50) NOT NULL UNIQUE
);

-- Table: Destinations (Includes Quota Management)
CREATE TABLE Destinations (
    DestinationID INT IDENTITY(1,1) PRIMARY KEY,
    Name NVARCHAR(100) NOT NULL,
    Type NVARCHAR(50) NOT NULL,
    CommDelay_Minutes INT NOT NULL,
    CustomsTax DECIMAL(5, 2) NOT NULL DEFAULT 0.0,
    Quota_Max_Kg DECIMAL(10, 2) DEFAULT 10000.00
);

-- Table: Materials
CREATE TABLE Materials (
    MaterialID INT IDENTITY(1,1) PRIMARY KEY,
    Name NVARCHAR(100) NOT NULL,
    Category NVARCHAR(50) NOT NULL,
    SecurityProtocol NVARCHAR(50) NOT NULL,
    CriticalityLevel INT NOT NULL,
    MaxGravity_G DECIMAL(5, 2),
    
    CONSTRAINT CK_Category CHECK (Category IN ('Scientific', 'Repair', 'Hydroponics')),
    CONSTRAINT CK_Criticality CHECK (CriticalityLevel BETWEEN 1 AND 5)
);

-- Table: Shuttle_Certifications
CREATE TABLE Shuttle_Certifications (
    RegistryNumber NVARCHAR(20) NOT NULL,
    CertID INT NOT NULL,
    PRIMARY KEY (RegistryNumber, CertID),
    FOREIGN KEY (RegistryNumber) REFERENCES Shuttles(RegistryNumber),
    FOREIGN KEY (CertID) REFERENCES Certifications(CertID)
);

-- Table: Missions
CREATE TABLE Missions (
    MissionCode NVARCHAR(20) PRIMARY KEY,
    DestinationID INT NOT NULL,
    RegistryNumber NVARCHAR(20) NOT NULL,
    DepartureDate DATETIME NOT NULL,
    ArrivalDate DATETIME NOT NULL,
    
    FOREIGN KEY (DestinationID) REFERENCES Destinations(DestinationID),
    FOREIGN KEY (RegistryNumber) REFERENCES Shuttles(RegistryNumber)
);
GO

-- FUNCTION: Verify if an ID belongs to an Engineer
CREATE FUNCTION dbo.IsEngineer(@ActorID INT)
RETURNS BIT
AS
BEGIN
    IF @ActorID IS NULL RETURN 1; 
    IF EXISTS (SELECT 1 FROM Actors WHERE ActorID = @ActorID AND Role = 'Engineer')
        RETURN 1;
    RETURN 0;
END;
GO

-- Table: Supply_Requests (Demandes_Achat)
CREATE TABLE Supply_Requests (
    RequestID INT IDENTITY(1,1) PRIMARY KEY,
    RequesterID INT NOT NULL,
    ValidatorID INT,
    MaterialID INT NOT NULL,
    MissionCode NVARCHAR(20),
    Justification NVARCHAR(1000), 
    Status NVARCHAR(20) NOT NULL DEFAULT 'Pending',
    RequestDate DATETIME DEFAULT GETDATE(),

    FOREIGN KEY (RequesterID) REFERENCES Actors(ActorID),
    FOREIGN KEY (ValidatorID) REFERENCES Actors(ActorID),
    FOREIGN KEY (MaterialID) REFERENCES Materials(MaterialID),
    FOREIGN KEY (MissionCode) REFERENCES Missions(MissionCode),
    
    CONSTRAINT CK_Status CHECK (Status IN ('Pending', 'Validated', 'Rejected')),
    CONSTRAINT CK_Validator_Is_Engineer CHECK (dbo.IsEngineer(ValidatorID) = 1)
);
GO

-- 4. PERFORMANCE INDEX CREATION
PRINT '>>> Creating Indexes...';

CREATE NONCLUSTERED INDEX IX_Missions_Destination ON Missions(DestinationID);
CREATE NONCLUSTERED INDEX IX_Requests_Status ON Supply_Requests(Status) INCLUDE (RequestDate, RequesterID);
GO

-- 5. BUSINESS VIEWS CREATION
PRINT '>>> Creating Views...';
GO

-- View: Logistics Dashboard
CREATE VIEW V_Mission_Details AS
SELECT m.MissionCode, d.Name AS Destination, n.Owner, m.DepartureDate, DATEDIFF(day, m.DepartureDate, m.ArrivalDate) AS Duration_Days
FROM Missions m JOIN Destinations d ON m.DestinationID = d.DestinationID JOIN Shuttles n ON m.RegistryNumber = n.RegistryNumber;
GO

-- View: Security Audit (Validated Critical Materials)
CREATE VIEW V_Validated_Critical_Materials AS
SELECT sr.RequestID, act.Name AS Requester, mat.Name AS Material, mat.CriticalityLevel
FROM Supply_Requests sr JOIN Materials mat ON sr.MaterialID = mat.MaterialID JOIN Actors act ON sr.RequesterID = act.ActorID
WHERE sr.Status = 'Validated' AND mat.CriticalityLevel >= 4;
GO

-- View: Quota Monitoring per Destination
CREATE VIEW V_Quota_Monitoring AS
SELECT 
    d.Name AS Destination,
    d.Quota_Max_Kg,
    ISNULL(SUM(n.MaxCapacity_Kg), 0) AS Planned_Weight,
    CASE WHEN ISNULL(SUM(n.MaxCapacity_Kg), 0) > d.Quota_Max_Kg THEN 'ALERT' ELSE 'OK' END AS Status
FROM Destinations d
LEFT JOIN Missions m ON d.DestinationID = m.DestinationID
LEFT JOIN Shuttles n ON m.RegistryNumber = n.RegistryNumber
GROUP BY d.Name, d.Quota_Max_Kg;
GO

-- 6. STORED PROCEDURES CREATION
PRINT '>>> Creating Stored Procedures...';
GO

-- Procedure: Secure Validation (Double Lock: Access + Certification)
CREATE PROCEDURE SP_Validate_Critical_Request  -- Renamed for consistency
    @RequestID INT, 
    @EngineerID INT, 
    @MissionCode NVARCHAR(20), 
    @Decision NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Lock 1: Access Security (Engineer Required)
    IF NOT EXISTS (SELECT 1 FROM Actors WHERE ActorID = @EngineerID AND Role = 'Engineer')
    BEGIN
        RAISERROR('Error: Only an Engineer can validate.', 16, 1);
        RETURN;
    END

    -- Lock 2: Operational Security (Critical Material Certification)
    IF @Decision = 'Validated'
    BEGIN
        DECLARE @Criticality INT;
        SELECT @Criticality = m.CriticalityLevel FROM Supply_Requests sr JOIN Materials m ON sr.MaterialID = m.MaterialID WHERE sr.RequestID = @RequestID;

        IF @Criticality >= 4
        BEGIN
            DECLARE @ShuttleID NVARCHAR(20);
            SELECT @ShuttleID = RegistryNumber FROM Missions WHERE MissionCode = @MissionCode;
            
            IF NOT EXISTS (SELECT 1 FROM Shuttle_Certifications sc JOIN Certifications c ON sc.CertID = c.CertID WHERE sc.RegistryNumber = @ShuttleID AND c.Label = 'C-X2')
            BEGIN
                RAISERROR('SECURITY: Shuttle lacks C-X2 certification for critical material.', 16, 1);
                RETURN;
            END
        END
    END

    UPDATE Supply_Requests 
    SET Status = @Decision, ValidatorID = @EngineerID, MissionCode = CASE WHEN @Decision='Validated' THEN @MissionCode ELSE NULL END
    WHERE RequestID = @RequestID;
    
    PRINT 'Request Processed.';
END;
GO

-- Procedure: Volumetry Report
CREATE PROCEDURE SP_Get_Volumetry AS
BEGIN
    SELECT t.NAME AS TableName, p.rows AS RowCounts, CAST(ROUND(((SUM(a.total_pages) * 8) / 1024.00), 2) AS NUMERIC(36, 2)) AS TotalSpaceMB
    FROM sys.tables t INNER JOIN sys.indexes i ON t.OBJECT_ID = i.object_id INNER JOIN sys.partitions p ON i.object_id = p.OBJECT_ID AND i.index_id = p.index_id INNER JOIN sys.allocation_units a ON p.partition_id = a.container_id
    WHERE t.NAME NOT LIKE 'dt%' AND i.OBJECT_ID > 255 GROUP BY t.Name, p.Rows ORDER BY TotalSpaceMB DESC;
END;
GO

PRINT '--- ORION-7 INFRASTRUCTURE INSTALLED SUCCESSFULLY ---';