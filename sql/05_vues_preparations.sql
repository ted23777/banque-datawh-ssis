/* =====================================================================
   05_vues_preparation.sql
   Une vue de préparation par table de l'entrepôt alimentée par SSIS.
   Chaque vue lit le staging, et pour la prochaine couche renvoie :
     - les colonnes converties au type exact de la table cible
       (TRY_CONVERT : une valeur invalide devient NULL au lieu de planter) ;
     - Etape et CleSource, pour tracer un éventuel rejet ;
     - MotifRejet : NULL si la ligne est valide, sinon la raison du refus.
   Dans SSIS, un Fractionnement conditionnel envoie les lignes dont
   MotifRejet n'est pas NULL vers etl.Rejets, puis des Recherches (Lookup)
   remplacent les identifiants source par les clés de l'entrepôt.

   Pourquoi convertir en SQL plutôt que dans SSIS : c'est plus simple à
   lire et à tester (un SELECT suffit), et la conversion des décimaux
   ("0.29") ne dépend pas des paramètres régionaux du poste, alors qu'en
   SSIS elle peut échouer, c'est ma solution pour gérer ce risque.
   ===================================================================== */

   USE BankDW;
GO

/* ---------- Districts ---------- */
CREATE OR ALTER VIEW stg.v_district
AS
WITH t AS (
    SELECT A1,
           TRY_CONVERT(INT, A1)                                    AS DistrictId,
           CAST(LTRIM(RTRIM(A2)) AS NVARCHAR(50))                  AS DistrictName,
           CAST(LTRIM(RTRIM(A3)) AS NVARCHAR(50))                  AS RegionName,
           TRY_CONVERT(INT, A4)                                    AS NbHabitants,
           TRY_CONVERT(SMALLINT, A9)                               AS NbVilles,
           TRY_CONVERT(DECIMAL(5,1), A10)                          AS PartUrbaine,
           TRY_CONVERT(INT, A11)                                   AS SalaireMoyen,
           TRY_CONVERT(DECIMAL(5,2), NULLIF(LTRIM(RTRIM(A12)), '?')) AS TauxChomage1995,  -- "?" -> NULL
           TRY_CONVERT(DECIMAL(5,2), A13)                          AS TauxChomage1996,
           TRY_CONVERT(SMALLINT, A14)                              AS EntrepreneursPour1000,
           TRY_CONVERT(INT, NULLIF(LTRIM(RTRIM(A15)), '?'))        AS NbCrimes1995,       -- "?" -> NULL
           TRY_CONVERT(INT, A16)                                   AS NbCrimes1996
    FROM stg.district
)
SELECT DistrictId, DistrictName, RegionName, NbHabitants, NbVilles, PartUrbaine,
       SalaireMoyen, TauxChomage1995, TauxChomage1996, EntrepreneursPour1000,
       NbCrimes1995, NbCrimes1996,
       CAST(N'DimDistrict' AS NVARCHAR(30)) AS Etape,
       CAST(A1 AS NVARCHAR(50))             AS CleSource,
       CAST(CASE
            WHEN DistrictId IS NULL THEN N'Identifiant de district invalide'
            WHEN DistrictName = N'' OR RegionName = N'' THEN N'Nom de district ou de région vide'
            WHEN NbHabitants IS NULL OR NbVilles IS NULL OR PartUrbaine IS NULL
              OR SalaireMoyen IS NULL OR TauxChomage1996 IS NULL
              OR EntrepreneursPour1000 IS NULL OR NbCrimes1996 IS NULL
                 THEN N'Valeur numérique invalide'
       END AS NVARCHAR(100)) AS MotifRejet
FROM t;
GO