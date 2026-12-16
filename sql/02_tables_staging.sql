/* =====================================================================
   02_tables_staging.sql
   Tables de staging : une par fichier source Berka (.asc).
   Principe : on charge les fichiers TELS QUELS, toutes les colonnes en
   texte (VARCHAR) sans aucune conversion ici : un fichier mal formé ne fait
   donc jamais échouer le chargement. Les conversions (dates, nombres) et
   les contrôles de qualité se font ensuite, dans le package SSIS qui
   alimente l'entrepôt (schéma dw).
   La colonne DateChargement est remplie automatiquement à l'insertion(valeur par
   défaut) et n'est pas à mapper dans SSIS : pourquoi je l'ajoute pour le logging et avoir un suivi 
   des insertions des données pour un audit plus tard en cas de soucis.
   ===================================================================== */

USE BankDW;
GO

DROP TABLE IF EXISTS stg.account, stg.client, stg.disp, stg.district,
                     stg.loan, stg.card, stg.[order], stg.trans;
GO

-- account.asc : 4 500 comptes
CREATE TABLE stg.account (
    account_id     VARCHAR(20),
    district_id    VARCHAR(20),
    frequency      VARCHAR(50),
    [date]         VARCHAR(20),     -- format AAMMJJ, ex. 930101
    DateChargement DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
);

-- client.asc : 5 369 clients
CREATE TABLE stg.client (
    client_id      VARCHAR(20),
    birth_number   VARCHAR(20),     -- AAMMJJ, mois + 50 pour les femmes
    district_id    VARCHAR(20),
    DateChargement DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
);

-- disp.asc : 5 369 liens client / compte (OWNER ou DISPONENT)
CREATE TABLE stg.disp (
    disp_id        VARCHAR(20),
    client_id      VARCHAR(20),
    account_id     VARCHAR(20),
    [type]         VARCHAR(20),
    DateChargement DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
);

-- district.asc : 77 districts, colonnes nommées A1 à A16 dans la source
CREATE TABLE stg.district (
    A1  VARCHAR(20),   -- identifiant du district
    A2  VARCHAR(50),   -- nom du district
    A3  VARCHAR(50),   -- région
    A4  VARCHAR(20),   -- nombre d'habitants
    A5  VARCHAR(20),   -- communes de moins de 500 habitants
    A6  VARCHAR(20),   -- communes de 500 à 1 999 habitants
    A7  VARCHAR(20),   -- communes de 2 000 à 9 999 habitants
    A8  VARCHAR(20),   -- communes de 10 000 habitants et plus
    A9  VARCHAR(20),   -- nombre de villes
    A10 VARCHAR(20),   -- part de population urbaine (%)
    A11 VARCHAR(20),   -- salaire moyen
    A12 VARCHAR(20),   -- taux de chômage 1995 (contient un "?")
    A13 VARCHAR(20),   -- taux de chômage 1996
    A14 VARCHAR(20),   -- entrepreneurs pour 1 000 habitants
    A15 VARCHAR(20),   -- crimes commis en 1995 (contient un "?")
    A16 VARCHAR(20),   -- crimes commis en 1996
    DateChargement DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
);

-- loan.asc : 682 prêts
CREATE TABLE stg.loan (
    loan_id        VARCHAR(20),
    account_id     VARCHAR(20),
    [date]         VARCHAR(20),
    amount         VARCHAR(20),
    duration       VARCHAR(20),
    payments       VARCHAR(20),
    [status]       VARCHAR(5),      -- A, B, C ou D
    DateChargement DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
);

-- card.asc : 892 cartes
CREATE TABLE stg.card (
    card_id        VARCHAR(20),
    disp_id        VARCHAR(20),
    [type]         VARCHAR(20),
    issued         VARCHAR(30),     -- format "AAMMJJ 00:00:00"
    DateChargement DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
);

-- order.asc : 6 471 ordres de paiement permanents
CREATE TABLE stg.[order] (
    order_id       VARCHAR(20),
    account_id     VARCHAR(20),
    bank_to        VARCHAR(10),
    account_to     VARCHAR(20),
    amount         VARCHAR(20),
    k_symbol       VARCHAR(20),
    DateChargement DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
);

-- trans.asc : 1 056 320 transactions 
CREATE TABLE stg.trans (
    trans_id       VARCHAR(20),
    account_id     VARCHAR(20),
    [date]         VARCHAR(20),
    [type]         VARCHAR(20),
    operation      VARCHAR(30),
    amount         VARCHAR(20),
    balance        VARCHAR(20),
    k_symbol       VARCHAR(20),
    bank           VARCHAR(10),
    account        VARCHAR(20),
    DateChargement DATETIME2(0) NOT NULL DEFAULT SYSDATETIME()
);
GO

-- POUR Vérification doit lister 8 tables
SELECT name FROM sys.tables WHERE SCHEMA_NAME(schema_id) = N'stg' ORDER BY name;
GO
