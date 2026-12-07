/* =====================================================================
   01_creation_base.sql
   Crée la base BankDW et ses trois schémas :
     stg  : zone de staging (données brutes, tout en texte)
     dw   : entrepôt (dimensions et faits selon le modèle en étoile)
     mart : data marts (vues métier pour la restitution)
   À exécuter une seule fois pour créer la table architecture semblable à l'architecture médaillon.
   ===================================================================== */

IF DB_ID(N'BankDW') IS NULL /* Le N est  préfixe Unicode de T-SQL 
      qui indique que la chaîne est de type NVARCHAR (Unicode) plutôt que VARCHAR*/
    CREATE DATABASE BankDW;
GO

USE BankDW;
GO

IF SCHEMA_ID(N'stg') IS NULL EXEC (N'CREATE SCHEMA stg');
IF SCHEMA_ID(N'dw')  IS NULL EXEC (N'CREATE SCHEMA dw');
IF SCHEMA_ID(N'mart') IS NULL EXEC (N'CREATE SCHEMA mart');
GO

-- Vérification : doit renvoyer stg, dw et mart
SELECT name FROM sys.schemas WHERE name IN (N'stg', N'dw', N'mart');
GO
