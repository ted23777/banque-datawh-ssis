/* =====================================================================
   04_alimentation_dimdate.sql
   Remplit la dimension calendrier du 01/01/1993 au 31/12/1999, ce qui
   couvre toutes les dates des données Berka (1993 à 1998).
   Les noms de jours et de mois sont écrits en dur (CHOOSE) pour ne pas
   dépendre de la langue ni du paramètre DATEFIRST du serveur.
   Relançable : la table est vidée avant d'être remplie.
   ===================================================================== */

USE BankDW;
GO

-- Vider la table (DELETE et non TRUNCATE, à cause des clés étrangères)
DELETE FROM dw.DimDate;
GO

DECLARE @Debut DATE = '1993-01-01',
        @Fin   DATE = '1999-12-31';

WITH Nombres AS (
    -- génère 0, 1, 2, ... autant de lignes que de jours
    SELECT TOP (DATEDIFF(DAY, @Debut, @Fin) + 1)
           ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1 AS n
    FROM sys.all_objects AS a
    CROSS JOIN sys.all_objects AS b
),
Jours AS (
    SELECT DATEADD(DAY, n, @Debut) AS d FROM Nombres
),
Calcul AS (
    SELECT d,
           -- 01/01/1900 était un lundi : 1 = lundi ... 7 = dimanche
           DATEDIFF(DAY, '1900-01-01', d) % 7 + 1 AS js
    FROM Jours
)
INSERT INTO dw.DimDate (DateKey, [Date], Annee, Trimestre, LibelleTrimestre, Mois, NomMois,
                        AnneeMois, JourDuMois, JourSemaine, NomJour, EstWeekEnd, EstFinDeMois)
SELECT
    YEAR(d) * 10000 + MONTH(d) * 100 + DAY(d),
    d,
    YEAR(d),
    DATEPART(QUARTER, d),
    CONCAT(YEAR(d), '-T', DATEPART(QUARTER, d)),
    MONTH(d),
    CHOOSE(MONTH(d), N'janvier', N'février', N'mars', N'avril', N'mai', N'juin',
                     N'juillet', N'août', N'septembre', N'octobre', N'novembre', N'décembre'),
    CONVERT(CHAR(7), d, 126),          -- AAAA-MM
    DAY(d),
    js,
    CHOOSE(js, N'lundi', N'mardi', N'mercredi', N'jeudi', N'vendredi', N'samedi', N'dimanche'),
    CASE WHEN js IN (6, 7) THEN 1 ELSE 0 END,
    CASE WHEN d = EOMONTH(d) THEN 1 ELSE 0 END
FROM Calcul;
GO

-- Vérifications
SELECT COUNT(*) AS NbJours, MIN([Date]) AS Premier, MAX([Date]) AS Dernier
FROM dw.DimDate;                      

SELECT TOP (7) DateKey, [Date], NomJour, NomMois, LibelleTrimestre, EstWeekEnd
FROM dw.DimDate ORDER BY DateKey;     
GO
