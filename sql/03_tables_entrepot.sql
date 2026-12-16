/* =====================================================================
   03_tables_entrepot.sql
   Entrepôt de données (schéma dw), modèle en étoile avec un flocon :

     DimRegion <── DimDistrict <── DimClient <── DimAccount
                        ^                           ^   ^
                        └───────────────────────────┘   │
     DimDate, DimTransactionType ──> FactTransaction ───┤
     DimDate, DimLoanStatus      ──> FactLoan ──────────┘

   - Le flocon : la région est sortie de DimDistrict dans sa propre table
     (DimRegion), au lieu d'être répétée sur chaque district.
   - Clés de substitution (xxxKey, IDENTITY) dans les dimensions ; les
     identifiants de la source sont conservés (xxxId) pour les Lookup SSIS.
   - DimDate a une clé "intelligente" AAAAMMJJ (ex. 19930101).
   - Les tables sont créées vides ; elles sont alimentées par SSIS,
     sauf DimDate (script 04) et DimLoanStatus (référentiel fixe, ci-dessous).
   ===================================================================== */

USE BankDW;
GO

-- Suppression dans l'ordre inverse des dépendances (relance possible)
DROP TABLE IF EXISTS dw.FactTransaction, dw.FactLoan;
DROP TABLE IF EXISTS dw.DimAccount;
DROP TABLE IF EXISTS dw.DimClient;
DROP TABLE IF EXISTS dw.DimDistrict;
DROP TABLE IF EXISTS dw.DimRegion, dw.DimDate, dw.DimTransactionType, dw.DimLoanStatus;
GO

/* ---------- Dimension calendrier ---------- */
CREATE TABLE dw.DimDate (
    DateKey         INT          NOT NULL CONSTRAINT PK_DimDate PRIMARY KEY,  -- AAAAMMJJ
    [Date]          DATE         NOT NULL,
    Annee           SMALLINT     NOT NULL,
    Trimestre       TINYINT      NOT NULL,
    LibelleTrimestre CHAR(7)     NOT NULL,  -- AAAA-T1
    Mois            TINYINT      NOT NULL,
    NomMois         NVARCHAR(10) NOT NULL,
    AnneeMois       CHAR(7)      NOT NULL,  -- AAAA-MM
    JourDuMois      TINYINT      NOT NULL,
    JourSemaine     TINYINT      NOT NULL,  -- 1 = lundi ... 7 = dimanche
    NomJour         NVARCHAR(10) NOT NULL,
    EstWeekEnd      BIT          NOT NULL,
    EstFinDeMois    BIT          NOT NULL
);

/* ---------- Flocon géographique ---------- */
CREATE TABLE dw.DimRegion (
    RegionKey   INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimRegion PRIMARY KEY,
    RegionName  NVARCHAR(50)      NOT NULL CONSTRAINT UQ_DimRegion_Name UNIQUE
);

CREATE TABLE dw.DimDistrict (
    DistrictKey          INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimDistrict PRIMARY KEY,
    DistrictId           INT          NOT NULL CONSTRAINT UQ_DimDistrict_Id UNIQUE,  -- A1
    DistrictName         NVARCHAR(50) NOT NULL,                                       -- A2
    RegionKey            INT          NOT NULL CONSTRAINT FK_DimDistrict_Region
                                          REFERENCES dw.DimRegion (RegionKey),        -- A3
    NbHabitants          INT          NOT NULL,       -- A4
    NbVilles             SMALLINT     NOT NULL,       -- A9
    PartUrbaine          DECIMAL(5,1) NOT NULL,       -- A10, en %
    SalaireMoyen         INT          NOT NULL,       -- A11
    TauxChomage1995      DECIMAL(5,2) NULL,           -- A12 ("?" dans la source -> NULL)
    TauxChomage1996      DECIMAL(5,2) NOT NULL,       -- A13
    EntrepreneursPour1000 SMALLINT    NOT NULL,       -- A14
    NbCrimes1995         INT          NULL,           -- A15 ("?" dans la source -> NULL)
    NbCrimes1996         INT          NOT NULL        -- A16
);

/* ---------- Clients et comptes ---------- */
CREATE TABLE dw.DimClient (
    ClientKey    INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimClient PRIMARY KEY,
    ClientId     INT          NOT NULL CONSTRAINT UQ_DimClient_Id UNIQUE,
    DateNaissance DATE        NOT NULL,   -- déduite de birth_number
    Sexe         CHAR(1)      NOT NULL CONSTRAINT CK_DimClient_Sexe CHECK (Sexe IN ('F', 'H')),
    TrancheAge   NVARCHAR(20) NOT NULL,   -- âge au 01/01/1999, ex. "35-49 ans"
    DistrictKey  INT          NOT NULL CONSTRAINT FK_DimClient_District
                                  REFERENCES dw.DimDistrict (DistrictKey)
);

CREATE TABLE dw.DimAccount (
    AccountKey        INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimAccount PRIMARY KEY,
    AccountId         INT          NOT NULL CONSTRAINT UQ_DimAccount_Id UNIQUE,
    CodeFrequence     NVARCHAR(30) NOT NULL,   -- valeur source, ex. POPLATEK MESICNE
    FrequenceReleve   NVARCHAR(30) NOT NULL,   -- libellé français, ex. Mensuel
    DateOuvertureKey  INT          NOT NULL CONSTRAINT FK_DimAccount_Date
                                       REFERENCES dw.DimDate (DateKey),
    DistrictKey       INT          NOT NULL CONSTRAINT FK_DimAccount_District
                                       REFERENCES dw.DimDistrict (DistrictKey),   -- agence
    TitulaireClientKey INT         NOT NULL CONSTRAINT FK_DimAccount_Client
                                       REFERENCES dw.DimClient (ClientKey),       -- disp.type = OWNER
    ACoTitulaire      BIT          NOT NULL    -- au moins un DISPONENT sur le compte
);

/* ---------- Types de transaction (dimension "fourre-tout") ----------
   Une ligne par combinaison type / operation / k_symbol rencontrée.
   Valeur vide ou espace dans la source -> code 'ND' (non défini).      */
CREATE TABLE dw.DimTransactionType (
    TransactionTypeKey INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimTransactionType PRIMARY KEY,
    CodeType           NVARCHAR(20) NOT NULL,
    CodeOperation      NVARCHAR(30) NOT NULL,
    CodeSymbole        NVARCHAR(20) NOT NULL,
    Sens               NVARCHAR(10) NOT NULL,   -- Crédit ou Débit
    LibelleOperation   NVARCHAR(50) NOT NULL,
    LibelleSymbole     NVARCHAR(50) NOT NULL,
    CONSTRAINT UQ_DimTransactionType UNIQUE (CodeType, CodeOperation, CodeSymbole)
);

/* ---------- Statut des prêts (référentiel fixe, 4 valeurs) ---------- */
CREATE TABLE dw.DimLoanStatus (
    LoanStatusKey   TINYINT      NOT NULL CONSTRAINT PK_DimLoanStatus PRIMARY KEY,
    CodeStatut      CHAR(1)      NOT NULL CONSTRAINT UQ_DimLoanStatus_Code UNIQUE,
    LibelleStatut   NVARCHAR(60) NOT NULL,
    EstTermine      BIT          NOT NULL,
    EstEnDefaut     BIT          NOT NULL
);

INSERT INTO dw.DimLoanStatus (LoanStatusKey, CodeStatut, LibelleStatut, EstTermine, EstEnDefaut)
VALUES (1, 'A', N'Terminé, remboursé sans incident', 1, 0),
       (2, 'B', N'Terminé, non remboursé',           1, 1),
       (3, 'C', N'En cours, sans incident',          0, 0),
       (4, 'D', N'En cours, client en impayé',       0, 1);

/* ---------- Faits ---------- */
CREATE TABLE dw.FactTransaction (
    TransactionId      INT           NOT NULL CONSTRAINT PK_FactTransaction PRIMARY KEY,  -- trans_id
    AccountKey         INT           NOT NULL CONSTRAINT FK_FactTransaction_Account
                                         REFERENCES dw.DimAccount (AccountKey),
    DateKey            INT           NOT NULL CONSTRAINT FK_FactTransaction_Date
                                         REFERENCES dw.DimDate (DateKey),
    TransactionTypeKey INT           NOT NULL CONSTRAINT FK_FactTransaction_Type
                                         REFERENCES dw.DimTransactionType (TransactionTypeKey),
    Montant            DECIMAL(15,2) NOT NULL,   -- toujours positif dans la source
    MontantSigne       DECIMAL(15,2) NOT NULL,   -- + crédit, - débit
    SoldeApres         DECIMAL(15,2) NOT NULL,   -- balance
    BanquePartenaire   CHAR(2)       NULL,
    ComptePartenaire   VARCHAR(20)   NULL
);

CREATE TABLE dw.FactLoan (
    LoanId          INT           NOT NULL CONSTRAINT PK_FactLoan PRIMARY KEY,   -- loan_id
    AccountKey      INT           NOT NULL CONSTRAINT FK_FactLoan_Account
                                      REFERENCES dw.DimAccount (AccountKey),
    DateOctroiKey   INT           NOT NULL CONSTRAINT FK_FactLoan_Date
                                      REFERENCES dw.DimDate (DateKey),
    LoanStatusKey   TINYINT       NOT NULL CONSTRAINT FK_FactLoan_Status
                                      REFERENCES dw.DimLoanStatus (LoanStatusKey),
    Montant         DECIMAL(15,2) NOT NULL,
    DureeMois       SMALLINT      NOT NULL,
    Mensualite      DECIMAL(15,2) NOT NULL
);
GO

-- Vérification : doit lister 9 tables, et DimLoanStatus doit contenir 4 lignes
SELECT name FROM sys.tables WHERE SCHEMA_NAME(schema_id) = N'dw' ORDER BY name;
SELECT * FROM dw.DimLoanStatus;
GO
