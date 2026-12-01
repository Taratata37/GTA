-- scan_inscription.sql : formulaire scanné -> création (ou mise à jour) d'une fiche Personne
-- + liens Demander (accompagnement). Champs transmis par le composant « inscription » (scan = 1) :
-- :nom, :nomep, :prenom, :sexe ('M'/'F'), :tel, :sacs (ids Sacrement séparés par des virgules).
SELECT 'redirect' AS component, '../login' AS link
WHERE NOT EXISTS (SELECT 1 FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session'));

SET admin = EXISTS (SELECT 1 FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session') AND IdDoyenne IS NULL);
SET iddoy = (SELECT IdDoyenne FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session'));

-- ============================================================
-- 1. Valeurs normalisées (mêmes règles qu'inscription.sql)
-- ============================================================
SET nom_maj = REPLACE(UPPER(:nom), '6', '-');
SET nom_personne = CASE
    WHEN :sexe = 'M' THEN $nom_maj
    ELSE REPLACE(UPPER(:nomep), '6', '-')
END;
SET nom_jf = CASE WHEN :sexe = 'F' THEN $nom_maj END;
SET cle_tel = NULLIF(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(:tel, ' ', ''), '.', ''), '-', ''), '/', ''), '+33', '0'), '');
SET sacs_json = CASE WHEN json_valid('[' || :sacs || ']') THEN '[' || :sacs || ']' ELSE '[]' END;

SET valide = CASE
    WHEN :nom IS NOT NULL
     AND :sexe IN ('M', 'F')
     AND LENGTH(:nom) > 0
     AND (:sexe = 'F' OR COALESCE(LENGTH(:nomep), 0) = 0)
    THEN 1
END;

-- ============================================================
-- 2. Détection des doublons (même téléphone OU même nom + prénom)
-- ============================================================
SET doublons = CASE
    WHEN $valide IS NOT NULL AND :btnradio IS NULL THEN (
        WITH RECURSIVE brut(id, champ, val) AS (
            SELECT 0, 'prenom', :prenom
            UNION ALL SELECT 0, 'nom', $nom_personne
            UNION ALL SELECT 0, 'nomjf', $nom_jf
            UNION ALL SELECT IdPersonne, 'prenom', PrenomPersonne FROM Personne
            UNION ALL SELECT IdPersonne, 'nom', NomPersonne FROM Personne
            UNION ALL SELECT IdPersonne, 'nomjf', NomJfPersonne FROM Personne
        ),
        accents(i, src, dst) AS (
            VALUES
                (1,'à','A'), (2,'â','A'), (3,'ä','A'), (4,'á','A'), (5,'ã','A'), (6,'å','A'), (7,'À','A'), (8,'Â','A'),
                (9,'Ä','A'), (10,'Á','A'), (11,'Ã','A'), (12,'Å','A'), (13,'ç','C'), (14,'Ç','C'), (15,'é','E'), (16,'è','E'),
                (17,'ê','E'), (18,'ë','E'), (19,'É','E'), (20,'È','E'), (21,'Ê','E'), (22,'Ë','E'), (23,'î','I'), (24,'ï','I'),
                (25,'í','I'), (26,'ì','I'), (27,'Î','I'), (28,'Ï','I'), (29,'Í','I'), (30,'Ì','I'), (31,'ñ','N'), (32,'Ñ','N'),
                (33,'ô','O'), (34,'ö','O'), (35,'ó','O'), (36,'ò','O'), (37,'õ','O'), (38,'Ô','O'), (39,'Ö','O'), (40,'Ó','O'),
                (41,'Ò','O'), (42,'Õ','O'), (43,'û','U'), (44,'ü','U'), (45,'ú','U'), (46,'ù','U'), (47,'Û','U'), (48,'Ü','U'),
                (49,'Ú','U'), (50,'Ù','U'), (51,'ÿ','Y'), (52,'ý','Y'), (53,'Ý','Y'), (54,'œ','OE'), (55,'Œ','OE'), (56,'æ','AE'),
                (57,'Æ','AE'), (58,'ß','SS')
        ),
        plie(i, id, champ, val) AS (
            SELECT 0, id, champ, UPPER(val) FROM brut
            UNION ALL
            SELECT plie.i + 1, plie.id, plie.champ, REPLACE(plie.val, accents.src, accents.dst)
            FROM plie JOIN accents ON accents.i = plie.i + 1
        ),
        cle AS (
            SELECT id,
                MAX(CASE WHEN champ = 'prenom' THEN k END) AS prenom,
                MAX(CASE WHEN champ = 'nom'    THEN k END) AS nom,
                MAX(CASE WHEN champ = 'nomjf'  THEN k END) AS nomjf
            FROM (SELECT id, champ, NULLIF(TRIM(val), '') AS k FROM plie WHERE i = 58)
            GROUP BY id
        )
        SELECT json_group_array(p.IdPersonne)
        FROM Personne p
        JOIN cle e ON e.id = p.IdPersonne
        JOIN cle n ON n.id = 0
        WHERE NULLIF(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(p.TelephonePersonne, ' ', ''), '.', ''), '-', ''), '/', ''), '+33', '0'), '') = $cle_tel
           OR (
                e.prenom = n.prenom
                AND (   e.nom   IN (n.nom, n.nomjf)
                     OR e.nomjf IN (n.nom, n.nomjf))
              )
    )
END;
SET confirmer = CASE WHEN json_array_length($doublons) > 0 THEN 1 END;

-- ============================================================
-- 3a. Mise à jour d'une fiche existante (choix = 'maj:<id>')
-- ============================================================
UPDATE Personne SET
    NomPersonne       = COALESCE(NULLIF($nom_personne, ''), NomPersonne),
    PrenomPersonne    = :prenom,
    SexePersonne      = :sexe,
    NomJfPersonne     = COALESCE($nom_jf, NomJfPersonne),
    TelephonePersonne = COALESCE(NULLIF(:tel, ''), TelephonePersonne),
    IdSection         = CAST(sqlpage.cookie('IdSection') AS INTEGER),
    IdPromotion       = CAST(sqlpage.cookie('IdPromotion') AS INTEGER)
WHERE $valide IS NOT NULL
  AND :btnradio LIKE 'maj:%'
  AND IdPersonne = CAST(substr(:btnradio, 5) AS INTEGER);

-- Accompagnement : rattaché à la fiche mise à jour
INSERT OR IGNORE INTO Demander (idPersonne, IdSacrement)
SELECT CAST(substr(:btnradio, 5) AS INTEGER), sac.IdSacrement
FROM json_each($sacs_json) j
JOIN Sacrement sac ON sac.IdSacrement = CAST(j.value AS INTEGER)
WHERE :btnradio LIKE 'maj:%';

-- ============================================================
-- 3b. Création (aucun doublon, ou création confirmée)
-- ============================================================
INSERT INTO Personne (
    NomPersonne, PrenomPersonne, SexePersonne, NomJfPersonne, TelephonePersonne,
    DateinscriptionPersonne, IdSection, IdPromotion, pinPersonne
)
SELECT
    $nom_personne, :prenom, :sexe, $nom_jf, :tel,
    date('now'),
    CAST(sqlpage.cookie('IdSection') AS INTEGER),
    CAST(sqlpage.cookie('IdPromotion') AS INTEGER),
    substr(random(), 5, 6) || substr(random(), 5, 6)
WHERE $valide IS NOT NULL
    AND (:btnradio = 'creer' OR (:btnradio IS NULL AND $confirmer IS NULL));

-- Accompagnement : rattaché à la fiche créée (dernière fiche créée, retrouvée par nom + prénom + section/promotion)
INSERT OR IGNORE INTO Demander (idPersonne, IdSacrement)
SELECT per.IdPersonne, sac.IdSacrement
FROM json_each($sacs_json) j
JOIN Sacrement sac ON sac.IdSacrement = CAST(j.value AS INTEGER)
JOIN Personne per ON per.NomPersonne = $nom_personne
                 AND per.PrenomPersonne = :prenom
                 AND per.IdSection = CAST(sqlpage.cookie('IdSection') AS INTEGER)
                 AND per.IdPromotion = CAST(sqlpage.cookie('IdPromotion') AS INTEGER)
WHERE $valide IS NOT NULL
    AND (:btnradio = 'creer' OR (:btnradio IS NULL AND $confirmer IS NULL));

SELECT 'dynamic' AS component, sqlpage.run_sql('common_header.sql') AS properties;

-- ============================================================
-- 4. PAGE (confirmation de doublon, erreurs, ou formulaire de scan)
-- ============================================================

-- Erreurs de saisie
SELECT 'alert' AS component, 'Erreur de saisie' AS title,
    'Nom d''épouse impossible pour un homme.' AS description, 'alert-circle' AS icon, 'red' AS color
WHERE LENGTH(COALESCE(:nomep, '')) > 0 AND :sexe = 'M';

SELECT 'alert' AS component, 'Erreur de saisie' AS title,
    'Nom ou sexe illisible ou manquant : corrigez les champs ci-dessous puis renvoyez.' AS description,
    'alert-circle' AS icon, 'red' AS color
WHERE $valide IS NULL;

-- Confirmation de doublon
SELECT 'alert' AS component, 'Cette personne existe peut-être déjà' AS title,
    'Une ou plusieurs fiches ont le même téléphone ou le même nom et prénom.' AS description,
    'alert-triangle' AS icon, 'orange' AS color
WHERE $confirmer IS NOT NULL;

SELECT 'table' AS component, TRUE AS striped_rows WHERE $confirmer IS NOT NULL;
SELECT p.IdPersonne AS "n°", p.NomPersonne AS "Nom", p.PrenomPersonne AS "Prénom",
       p.TelephonePersonne AS "Téléphone"
FROM Personne p
WHERE p.IdPersonne IN (SELECT value FROM json_each($doublons)) AND $confirmer IS NOT NULL;

SELECT 'form' AS component, 'Que souhaitez-vous faire ?' AS title,
    'scan_inscription.sql' AS action, 'Valider' AS validate
WHERE $confirmer IS NOT NULL;

SELECT n AS name, 'hidden' AS type, COALESCE(v, '') AS value
FROM (
    SELECT 'nom' AS n, :nom AS v UNION ALL SELECT 'nomep', :nomep UNION ALL SELECT 'prenom', :prenom
    UNION ALL SELECT 'sexe', :sexe UNION ALL SELECT 'tel', :tel UNION ALL SELECT 'sacs', :sacs
)
WHERE $confirmer IS NOT NULL;

SELECT 1 AS ord,
    'Mettre à jour la fiche de ' || p.PrenomPersonne || ' ' || COALESCE(NULLIF(p.NomPersonne, ''), p.NomJfPersonne, '')
        || ' (n° ' || p.IdPersonne || ')' AS label,
    'maj:' || p.IdPersonne AS value, 'radio' AS type, 'btnradio' AS name
FROM Personne p
WHERE p.IdPersonne IN (SELECT value FROM json_each($doublons)) AND $confirmer IS NOT NULL
UNION ALL
SELECT 2, 'Créer une nouvelle fiche (il s''agit d''une autre personne)', 'creer', 'radio', 'btnradio'
WHERE $confirmer IS NOT NULL;

-- Succès
SELECT 'alert' AS component, 'Inscription enregistrée' AS title, 'check' AS icon, 'success' AS color
WHERE $valide IS NOT NULL AND (:btnradio = 'creer' OR :btnradio LIKE 'maj:%'
    OR (:btnradio IS NULL AND $confirmer IS NULL));

-- Formulaire de scan (composant « inscription », mode lecture)
SELECT 'inscription' AS component, 1 AS scan,
  (SELECT NomSection FROM Section WHERE IdSection = CAST(sqlpage.cookie('IdSection') AS INTEGER)) AS section,
  (SELECT NomPromotion FROM Promotion WHERE IdPromotion = CAST(sqlpage.cookie('IdPromotion') AS INTEGER)) AS promotion;

-- Sacrements (libellés pour l'affichage des cases accompagnement)
SELECT 's' AS kind, sac.IdSacrement AS id, sac.NomSacrement AS nom
FROM Sacrement sac
ORDER BY sac.NomSacrement;
