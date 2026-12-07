# Entrepôt de données bancaire avec SSIS et SQL Server

Alimentation d'un entrepôt de données en étoile (avec un flocon) à partir des données publiques d'une banque tchèque (jeu Berka, PKDD'99) : chargement des fichiers bruts, contrôle de qualité, traçage des rejets, puis data mart crédit.

## Besoin

Suivre l'activité de crédit d'une banque de détail : combien de prêts accordés, pour quels montants, et quel taux de défaut selon la région, le profil du titulaire ou l'année d'octroi. Les données sources sont un extrait de base de production : codes en tchèque, dates au format texte AAMMJJ, sexe codé dans le numéro de naissance, valeurs manquantes notées « ? ».

## Architecture

```
8 fichiers .asc ──SSIS──> staging (stg) ──vues SQL + SSIS──> entrepôt (dw) ──vues──> data mart (mart)
                                                              │
                                                              └──> etl.Rejets (lignes refusées + motif)
```

| Package SSIS | Rôle |
|---|---|
| `00_maitre.dtsx` | Vide l'entrepôt puis enchaîne les trois packages suivants |
| `10_staging.dtsx` | Charge 6 fichiers dans le staging, tels quels |
| `20_dimensions.dtsx` | Alimente région, district, client, compte, type de transaction |
| `30_faits.dtsx` | Alimente les prêts et les transactions |

Chaque flux suit le même schéma : vue de préparation SQL (conversion avec `TRY_CONVERT`, motif de rejet calculé) → fractionnement conditionnel (lignes invalides vers `etl.Rejets`) → recherches (Lookup) des clés de l'entrepôt → destination. Une ligne sans correspondance dans une dimension part aussi en rejet, avec son motif.

## Modèle

- **Faits :** `FactTransaction` (une ligne par transaction), `FactLoan` (une ligne par prêt)
- **Dimensions :** `DimDate` (rôles multiples : date de transaction, d'ouverture, d'octroi), `DimAccount`, `DimClient`, `DimDistrict`, `DimRegion` (flocon), `DimTransactionType` (dimension fourre-tout : type, opération, symbole), `DimLoanStatus`
- **Data mart :** `mart.v_pret`, `mart.v_credit_par_region`

Choix de conception :
- Staging entièrement en texte : un fichier mal formé ne fait jamais échouer le chargement brut.
- Clés de substitution dans les dimensions, remises à zéro à chaque rechargement complet pour rester stables.
- `SoldeApres` est une mesure semi-additive : elle ne se somme pas dans le temps.
- Conversions faites en SQL plutôt que dans SSIS : plus simples à tester, et indépendantes des paramètres régionaux du poste.

## Données

Fichiers bruts du concours PKDD'99, copiés dans le dépôt public [ldaniel/R_Bank_Berka](https://github.com/ldaniel/R_Bank_Berka) (dossier `data`). Non versionnés ici.

| Fichier | Lignes | Particularités constatées |
|---|---|---|
| trans.asc | 1 056 320 | `k_symbol` vide ou espace sur 535 314 lignes ; type « VYBER » absent de la documentation (16 666 lignes) |
| account.asc | 4 500 | |
| client.asc | 5 369 | Sexe codé dans le numéro de naissance (mois + 50 pour les femmes) |
| disp.asc | 5 369 | 4 500 titulaires, 869 cotitulaires |
| loan.asc | 682 | 76 prêts en défaut (statuts B et D) |
| district.asc | 77 | « ? » pour le chômage et les crimes de 1995 du district 69 |

## Résultats

- Lignes chargées par table et lignes rejetées :
- Durée d'un rechargement complet :
- Taux de défaut global et par région :

## Lancer le projet

1. SQL Server (testé sur une instance locale, authentification Windows), Visual Studio avec l'extension SQL Server Integration Services Projects.
2. Télécharger les 8 fichiers `.asc` dans `data/`.
3. Exécuter les scripts `sql/01` à `sql/06` dans l'ordre.

## Prochaines étapes

