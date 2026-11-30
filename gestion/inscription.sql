-- ============================================================
-- 1. Session
-- ============================================================
SELECT 'redirect' AS component, '../login' AS link
WHERE NOT EXISTS (
    SELECT 1
    FROM v_sessions_valides
    WHERE jeton = sqlpage.cookie('jeton_session')
);

-- Pas de section/promotion active : retour à l'accueil pour la choisir
SELECT 'redirect' AS component, '../index.sql?alerte=promotion' AS link
WHERE sqlpage.cookie('IdSection') IS NULL OR sqlpage.cookie('IdPromotion') IS NULL;

-- ============================================================
-- 2. Valeurs normalisées (calculées une seule fois)
-- ============================================================
SET nom_maj = REPLACE(UPPER(:nom), '6', '-');
SET nom_personne = CASE
    WHEN :sexe = 'M' THEN $nom_maj
    ELSE REPLACE(UPPER(:nomep), '6', '-')   -- femme : nom d'épouse (peut être vide), le nom de naissance va dans NomJfPersonne
END;
SET nom_jf = CASE WHEN :sexe = 'F' THEN $nom_maj END;
SET ville_maj = REPLACE(UPPER(:ville), '6', '-');

-- Clés de comparaison téléphone / courriel (les noms sont normalisés dans la requête de détection)
SET cle_tel = NULLIF(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(:tel, ' ', ''), '.', ''), '-', ''), '/', ''), '+33', '0'), '');
SET cle_courriel = NULLIF(LOWER(TRIM(:courriel)), '');

-- Saisie valide ? (mêmes règles qu'avant)
SET valide = CASE
    WHEN :nom IS NOT NULL
     AND :sexe IN ('M', 'F')
     AND LENGTH(:nom) > 0
     AND (:sexe = 'F' OR COALESCE(LENGTH(:nomep), 0) = 0)
    THEN 1
END;

-- ============================================================
-- 3. Détection des doublons (seulement tant qu'aucun choix n'a été fait)
--    même téléphone OU même courriel OU même couple nom + prénom
--    (accents et casse ignorés ; nom ou nom de jeune fille comparés aux deux colonnes existantes)
-- ============================================================
SET doublons = CASE
    WHEN $valide IS NOT NULL AND :choix IS NULL THEN (
        WITH RECURSIVE brut(id, champ, val) AS (
            -- id 0 = la saisie ; les autres = fiches existantes
            SELECT 0, 'prenom', :prenom
            UNION ALL SELECT 0, 'nom', $nom_personne
            UNION ALL SELECT 0, 'nomjf', $nom_jf
            UNION ALL SELECT IdPersonne, 'prenom', PrenomPersonne FROM Personne
            UNION ALL SELECT IdPersonne, 'nom', NomPersonne FROM Personne
            UNION ALL SELECT IdPersonne, 'nomjf', NomJfPersonne FROM Personne
        ),
        -- table de correspondance des caractères accentués (majuscules et minuscules)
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
        -- pliage récursif : un remplacement par itération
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
           OR NULLIF(LOWER(TRIM(p.CourrielPersonne)), '') = $cle_courriel
           OR (
                e.prenom = n.prenom
                AND (   e.nom   IN (n.nom, n.nomjf)
                     OR e.nomjf IN (n.nom, n.nomjf))
              )
    )
END;
SET confirmer = CASE WHEN json_array_length($doublons) > 0 THEN 1 END;

-- ============================================================
-- 4a. Mise à jour d'une fiche existante (choix = 'maj:<id>')
--     La date d'inscription, le PIN et les liens (sacrements,
--     formalités, venues) ne sont pas modifiés.
--     Un champ laissé vide dans la saisie ne remplace pas l'existant.
-- ============================================================
UPDATE Personne SET
    NomPersonne       = COALESCE(NULLIF($nom_personne, ''), NomPersonne),
    PrenomPersonne    = :prenom,
    SexePersonne      = :sexe,
    NomJfPersonne     = COALESCE($nom_jf, NomJfPersonne),
    TelephonePersonne = COALESCE(NULLIF(:tel, ''), TelephonePersonne),
    CourrielPersonne  = COALESCE(NULLIF(:courriel, ''), CourrielPersonne),
    IdSection         = CAST(:IdSection AS INTEGER),
    IdPromotion       = CAST(:IdPromotion AS INTEGER),
    RuePersonne       = COALESCE(NULLIF(:rue, ''), RuePersonne),
    CpPersonne        = COALESCE(NULLIF(:cp, ''), CpPersonne),
    VillePersonne     = COALESCE(NULLIF($ville_maj, ''), VillePersonne),
    IdEquipe          = CAST(:IdEquipe AS INTEGER)
WHERE $valide IS NOT NULL
  AND :btnradio LIKE 'maj:%'
  AND IdPersonne = CAST(substr(:btnradio, 5) AS INTEGER)
RETURNING 'redirect' AS component, '../detail.sql?id=' || IdPersonne AS link;

-- ============================================================
-- 4b. Création (aucun doublon, ou création confirmée)
-- ============================================================
INSERT INTO Personne (
    NomPersonne,
    PrenomPersonne,
    SexePersonne,
    NomJfPersonne,
    TelephonePersonne,
    CourrielPersonne,
    DateinscriptionPersonne,
    IdSection,
    IdPromotion,
    RuePersonne,
    CpPersonne,
    VillePersonne,
    IdEquipe,
    pinPersonne
)
SELECT
    $nom_personne,
    :prenom,
    :sexe,
    $nom_jf,
    :tel,
    :courriel,
    date('now'),
    CAST(:IdSection AS INTEGER),
    CAST(:IdPromotion AS INTEGER),
    :rue,
    :cp,
    $ville_maj,
    CAST(:IdEquipe AS INTEGER),
    substr(random(),5,6) || substr(random(),5,6)
WHERE $valide IS NOT NULL
    AND (:btnradio = 'creer' OR (:btnradio IS NULL AND $confirmer IS NULL))
RETURNING 'redirect' AS component, '../detail.sql?id=' || IdPersonne AS link;

select 'dynamic' as component, sqlpage.run_sql('common_header.sql') as properties;

-- ============================================================
-- 5. PAGE DE CONFIRMATION (affichée seulement si doublon détecté)
-- ============================================================
SELECT
    'alert' AS component,
    'Cette personne existe peut-être déjà' AS title,
    'Une ou plusieurs fiches ont le même téléphone, le même courriel ou le même nom et prénom. Les différences sont surlignées. En cas de mise à jour, la date d''inscription est conservée et les champs laissés vides ne remplacent pas les valeurs existantes.' AS description,
    'alert-triangle' AS icon,
    'orange' AS color
WHERE $confirmer IS NOT NULL;

SELECT 'table' AS component, TRUE AS striped_rows
WHERE $confirmer IS NOT NULL;

WITH cand AS (
    SELECT p.*
    FROM Personne p
    WHERE p.IdPersonne IN (SELECT value FROM json_each($doublons))
),
champs AS (
    SELECT c.IdPersonne, 1 AS ord, 'Nom (d''usage / d''épouse)' AS champ, c.NomPersonne AS ancien, $nom_personne AS nouveau FROM cand c
    UNION ALL SELECT c.IdPersonne, 2, 'Nom de jeune fille', c.NomJfPersonne, $nom_jf FROM cand c
    UNION ALL SELECT c.IdPersonne, 3, 'Prénom', c.PrenomPersonne, :prenom FROM cand c
    UNION ALL SELECT c.IdPersonne, 4, 'Sexe', c.SexePersonne, :sexe FROM cand c
    UNION ALL SELECT c.IdPersonne, 5, 'Téléphone', c.TelephonePersonne, :tel FROM cand c
    UNION ALL SELECT c.IdPersonne, 6, 'Courriel', c.CourrielPersonne, :courriel FROM cand c
    UNION ALL SELECT c.IdPersonne, 7, 'Section',
        (SELECT NomSection FROM SECTION WHERE IdSection = c.IdSection),
        (SELECT NomSection FROM SECTION WHERE IdSection = CAST(:IdSection AS INTEGER)) FROM cand c
    UNION ALL SELECT c.IdPersonne, 8, 'Promotion',
        (SELECT NomPromotion FROM PROMOTION WHERE IdPromotion = c.IdPromotion),
        (SELECT NomPromotion FROM PROMOTION WHERE IdPromotion = CAST(:IdPromotion AS INTEGER)) FROM cand c
    UNION ALL SELECT c.IdPersonne, 9, 'Équipe',
        (SELECT LibelleEquipe FROM Equipe WHERE IdEquipe = c.IdEquipe),
        (SELECT LibelleEquipe FROM Equipe WHERE IdEquipe = CAST(:IdEquipe AS INTEGER)) FROM cand c
    UNION ALL SELECT c.IdPersonne, 10, 'Rue', c.RuePersonne, :rue FROM cand c
    UNION ALL SELECT c.IdPersonne, 11, 'Code postal', c.CpPersonne, :cp FROM cand c
    UNION ALL SELECT c.IdPersonne, 12, 'Ville', c.VillePersonne, $ville_maj FROM cand c
    UNION ALL SELECT c.IdPersonne, 13, 'Date d''inscription', c.DateinscriptionPersonne, '(conservée)' FROM cand c
)
SELECT
   
    ch.champ AS "Champ",
    COALESCE(ch.ancien, '') AS "Valeur existante",
    COALESCE(ch.nouveau, '') AS "Valeur saisie",
    CASE
        WHEN ch.ord < 13
         AND COALESCE(CAST(ch.nouveau AS TEXT), '') <> ''
         AND COALESCE(CAST(ch.ancien AS TEXT), '') <> CAST(ch.nouveau AS TEXT)
        THEN 'yellow'
    END AS _sqlpage_color
FROM champs ch
JOIN Personne p ON p.IdPersonne = ch.IdPersonne
WHERE $confirmer IS NOT NULL
ORDER BY p.IdPersonne, ch.ord;

-- Formulaire de choix : renvoie toute la saisie en champs cachés
SELECT 'form' AS component, 'Que souhaitez-vous faire ?' AS title,
    'inscription.sql' AS action, 'Valider' AS validate
WHERE $confirmer IS NOT NULL;

SELECT n AS name, 'hidden' AS type, v AS value
FROM (
    SELECT 'nom' AS n, :nom AS v
    UNION ALL SELECT 'nomep', :nomep
    UNION ALL SELECT 'prenom', :prenom
    UNION ALL SELECT 'sexe', :sexe
    UNION ALL SELECT 'IdEquipe', :IdEquipe
    UNION ALL SELECT 'courriel', :courriel
    UNION ALL SELECT 'tel', :tel
    UNION ALL SELECT 'IdSection', :IdSection
    UNION ALL SELECT 'IdPromotion', :IdPromotion
    UNION ALL SELECT 'rue', :rue
    UNION ALL SELECT 'cp', :cp
    UNION ALL SELECT 'ville', :ville
)
WHERE $confirmer IS NOT NULL;

SELECT 1 AS ord,
        'Mettre à jour la fiche de ' || p.PrenomPersonne || ' ' || COALESCE(NULLIF(p.NomPersonne, ''), p.NomJfPersonne, '') || ' (n° ' || p.IdPersonne || ')' AS label,
        'maj:' || p.IdPersonne AS value,'radio' AS type, 'btnradio' as name
FROM Personne p
WHERE p.IdPersonne IN (SELECT value FROM json_each($doublons))
UNION ALL
SELECT 2, 'Créer une nouvelle fiche (il s''agit d''une autre personne)', 'creer','radio', 'btnradio'
WHERE $confirmer IS NOT NULL;

-- ============================================================
-- 6. FORMULAIRE (masqué pendant la confirmation)
-- ============================================================
SELECT
'alert' as component,
'Erreur de saisie' as title,
'Données incohérente : Nom d''épouse impossible' as description,
'alert-circle' as icon,
'red' as color
WHERE (LENGTH(:nomep) > 0 AND :sexe ='M') ;

SELECT
'alert' as component,
'Erreur de saisie' as title,
'Nom obligatoire' as description,
'alert-circle' as icon,
'red' as color
WHERE (LENGTH(:nom) < 1);

select
    'form'            as component,
	'Ajouter un participant' AS title,
    'inscription.sql' as action
WHERE $confirmer IS NULL;
SELECT 'nom' as name,'Nom' as label, :nom as value, FALSE as required WHERE $confirmer IS NULL;
SELECT 'nomep' as name, 'Nom d''épouse' as label,:nomep as value, FALSE as required WHERE $confirmer IS NULL;
SELECT 'prenom' as name,'Prénom' as label,:prenom as value, TRUE as required WHERE $confirmer IS NULL;
select
    'sexe'  as name,
    'select' as type,
    FALSE     as searchable,
	TRUE as required,
	:sexe as value,
    '[{"label": "Masculin", "value": "M"}, {"label": "Féminin", "value": "F"}]' as options
WHERE $confirmer IS NULL;
SELECT
    'IdEquipe'  AS name,
    'Équipe'    AS label,
    'select'    AS type,
    TRUE        AS searchable,
    FALSE       AS multiple,
    TRUE        AS required,
    json_group_array(
        json_object(
            'label', equ.LibelleEquipe,
            'value', equ.IdEquipe
        )
        ORDER BY  equ.LibelleEquipe ASC
    ) AS options
FROM Equipe equ
INNER JOIN v_sessions_valides scn ON (
    scn.IdDoyenne IS NULL          -- session sans doyenné : toutes les équipes
    OR scn.IdDoyenne = equ.IdDoyenne  -- session avec doyenné : équipes filtrées
)
WHERE scn.jeton = sqlpage.cookie('jeton_session')
AND equ.IdSection = sqlpage.cookie('IdSection')
HAVING $confirmer IS NULL;
SELECT 'courriel' as name,'Courriel' as label,:courriel as value, FALSE as required WHERE $confirmer IS NULL;
SELECT 'tel' as name,'Téléphone' as label,:tel as value, FALSE as required WHERE $confirmer IS NULL;
SELECT 'IdSection' as name,
	'Section' as label,
	'select' as type,
    TRUE     as searchable,
	FALSE    as multiple,
	TRUE as required,
    json_group_array(
		json_object(
			'label', sec.NomSection,
			'value', sec.IdSection,
            'selected',sec.IdSection =sqlpage.cookie('IdSection')
		)
	) as options
FROM section sec
HAVING $confirmer IS NULL;
SELECT 'IdPromotion' as name,
	'Promotion' as label,
	'select' as type,
    TRUE     as searchable,
	FALSE    as multiple,
	TRUE as required,
    json_group_array(
		json_object(
			'label', pro.NomPromotion,
			'value', pro.IdPromotion,
            'selected',pro.IdPromotion =sqlpage.cookie('IdPromotion')
		)
	) as options
FROM promotion pro
HAVING $confirmer IS NULL;
SELECT 'rue' as name,'Rue' as label,:rue as value, FALSE as required WHERE $confirmer IS NULL;
SELECT 'cp' as name,'Code postal' as label,:cp as value, FALSE as required WHERE $confirmer IS NULL;
SELECT 'ville' as name,'Ville' as label,:ville as value, FALSE as required WHERE $confirmer IS NULL;

select
    'modal'                as component,
    'form_modal_csv'  as id,
    'Import de masse' as title,
    TRUE                   as large,
    './charger_fichier.sql' as embed
WHERE $confirmer IS NULL;

SELECT 'text' as component, 'Pour un import en masse, l''utilisateur averti peut utiliser le chargement de fichier [CSV](#form_modal_csv)' as contents_md
WHERE $confirmer IS NULL;