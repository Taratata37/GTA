-- Clés normalisées pour la détection de doublons (utilisées par gestion/inscription.sql).
-- Version 2 : prénom et noms sont insensibles à la casse ET aux accents.
-- La table de correspondance (58 caractères) est appliquée en 6 couches de 10 REPLACE :
-- SQLite refuse ("parser stack overflow") plus d'environ 30 REPLACE imbriqués dans une même expression.
-- Toute modification de ces expressions doit être répercutée dans les SET / CTE de inscription.sql.
DROP VIEW IF EXISTS v_personne_cle;
CREATE VIEW v_personne_cle AS
WITH
c0 AS (
    SELECT IdPersonne,
           TelephonePersonne, CourrielPersonne,
           UPPER(PrenomPersonne) AS prenom, UPPER(NomPersonne) AS nom, UPPER(NomJfPersonne) AS nomjf
    FROM Personne
),
c1 AS (
    SELECT IdPersonne, TelephonePersonne, CourrielPersonne,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(prenom, 'à', 'A'), 'â', 'A'), 'ä', 'A'), 'á', 'A'), 'ã', 'A'), 'å', 'A'), 'À', 'A'), 'Â', 'A'), 'Ä', 'A'), 'Á', 'A') AS prenom,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(nom, 'à', 'A'), 'â', 'A'), 'ä', 'A'), 'á', 'A'), 'ã', 'A'), 'å', 'A'), 'À', 'A'), 'Â', 'A'), 'Ä', 'A'), 'Á', 'A') AS nom,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(nomjf, 'à', 'A'), 'â', 'A'), 'ä', 'A'), 'á', 'A'), 'ã', 'A'), 'å', 'A'), 'À', 'A'), 'Â', 'A'), 'Ä', 'A'), 'Á', 'A') AS nomjf
    FROM c0
),
c2 AS (
    SELECT IdPersonne, TelephonePersonne, CourrielPersonne,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(prenom, 'Ã', 'A'), 'Å', 'A'), 'ç', 'C'), 'Ç', 'C'), 'é', 'E'), 'è', 'E'), 'ê', 'E'), 'ë', 'E'), 'É', 'E'), 'È', 'E') AS prenom,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(nom, 'Ã', 'A'), 'Å', 'A'), 'ç', 'C'), 'Ç', 'C'), 'é', 'E'), 'è', 'E'), 'ê', 'E'), 'ë', 'E'), 'É', 'E'), 'È', 'E') AS nom,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(nomjf, 'Ã', 'A'), 'Å', 'A'), 'ç', 'C'), 'Ç', 'C'), 'é', 'E'), 'è', 'E'), 'ê', 'E'), 'ë', 'E'), 'É', 'E'), 'È', 'E') AS nomjf
    FROM c1
),
c3 AS (
    SELECT IdPersonne, TelephonePersonne, CourrielPersonne,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(prenom, 'Ê', 'E'), 'Ë', 'E'), 'î', 'I'), 'ï', 'I'), 'í', 'I'), 'ì', 'I'), 'Î', 'I'), 'Ï', 'I'), 'Í', 'I'), 'Ì', 'I') AS prenom,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(nom, 'Ê', 'E'), 'Ë', 'E'), 'î', 'I'), 'ï', 'I'), 'í', 'I'), 'ì', 'I'), 'Î', 'I'), 'Ï', 'I'), 'Í', 'I'), 'Ì', 'I') AS nom,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(nomjf, 'Ê', 'E'), 'Ë', 'E'), 'î', 'I'), 'ï', 'I'), 'í', 'I'), 'ì', 'I'), 'Î', 'I'), 'Ï', 'I'), 'Í', 'I'), 'Ì', 'I') AS nomjf
    FROM c2
),
c4 AS (
    SELECT IdPersonne, TelephonePersonne, CourrielPersonne,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(prenom, 'ñ', 'N'), 'Ñ', 'N'), 'ô', 'O'), 'ö', 'O'), 'ó', 'O'), 'ò', 'O'), 'õ', 'O'), 'Ô', 'O'), 'Ö', 'O'), 'Ó', 'O') AS prenom,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(nom, 'ñ', 'N'), 'Ñ', 'N'), 'ô', 'O'), 'ö', 'O'), 'ó', 'O'), 'ò', 'O'), 'õ', 'O'), 'Ô', 'O'), 'Ö', 'O'), 'Ó', 'O') AS nom,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(nomjf, 'ñ', 'N'), 'Ñ', 'N'), 'ô', 'O'), 'ö', 'O'), 'ó', 'O'), 'ò', 'O'), 'õ', 'O'), 'Ô', 'O'), 'Ö', 'O'), 'Ó', 'O') AS nomjf
    FROM c3
),
c5 AS (
    SELECT IdPersonne, TelephonePersonne, CourrielPersonne,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(prenom, 'Ò', 'O'), 'Õ', 'O'), 'û', 'U'), 'ü', 'U'), 'ú', 'U'), 'ù', 'U'), 'Û', 'U'), 'Ü', 'U'), 'Ú', 'U'), 'Ù', 'U') AS prenom,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(nom, 'Ò', 'O'), 'Õ', 'O'), 'û', 'U'), 'ü', 'U'), 'ú', 'U'), 'ù', 'U'), 'Û', 'U'), 'Ü', 'U'), 'Ú', 'U'), 'Ù', 'U') AS nom,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(nomjf, 'Ò', 'O'), 'Õ', 'O'), 'û', 'U'), 'ü', 'U'), 'ú', 'U'), 'ù', 'U'), 'Û', 'U'), 'Ü', 'U'), 'Ú', 'U'), 'Ù', 'U') AS nomjf
    FROM c4
),
c6 AS (
    SELECT IdPersonne, TelephonePersonne, CourrielPersonne,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(prenom, 'ÿ', 'Y'), 'ý', 'Y'), 'Ý', 'Y'), 'œ', 'OE'), 'Œ', 'OE'), 'æ', 'AE'), 'Æ', 'AE'), 'ß', 'SS') AS prenom,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(nom, 'ÿ', 'Y'), 'ý', 'Y'), 'Ý', 'Y'), 'œ', 'OE'), 'Œ', 'OE'), 'æ', 'AE'), 'Æ', 'AE'), 'ß', 'SS') AS nom,
           REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(nomjf, 'ÿ', 'Y'), 'ý', 'Y'), 'Ý', 'Y'), 'œ', 'OE'), 'Œ', 'OE'), 'æ', 'AE'), 'Æ', 'AE'), 'ß', 'SS') AS nomjf
    FROM c5
)
SELECT
    IdPersonne,
    -- téléphone sans séparateurs, +33 ramené à 0
    NULLIF(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(TelephonePersonne, ' ', ''), '.', ''), '-', ''), '/', ''), '+33', '0'), '') AS cle_tel,
    NULLIF(LOWER(TRIM(CourrielPersonne)), '') AS cle_courriel,
    NULLIF(TRIM(prenom), '') AS cle_prenom,
    NULLIF(TRIM(nom), '')    AS cle_nom,
    NULLIF(TRIM(nomjf), '')  AS cle_nomjf
FROM c6;
