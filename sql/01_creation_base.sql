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

IF SCHEMA_ID('stg')  IS NULL EXEC('CREATE SCHEMA stg');
IF SCHEMA_ID('dw')   IS NULL EXEC('CREATE SCHEMA dw');
IF SCHEMA_ID('mart') IS NULL EXEC('CREATE SCHEMA mart');
IF SCHEMA_ID('etl')  IS NULL EXEC('CREATE SCHEMA etl'); 

GO

-- Vérification : doit renvoyer stg, dw, mart et etl
SELECT name FROM sys.schemas WHERE name IN (N'stg', N'dw', N'mart');
GO
