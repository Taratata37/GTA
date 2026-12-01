-- Pas de section/promotion active : retour à l'accueil pour la choisir
SELECT 'redirect' AS component, '../index.sql?alerte=promotion' AS link
WHERE sqlpage.cookie('IdSection') IS NULL OR sqlpage.cookie('IdPromotion') IS NULL;

SELECT 'redirect' AS component, '../login.sql' AS link
WHERE NOT EXISTS (
    SELECT 1
    FROM v_sessions_valides
    WHERE jeton = sqlpage.cookie('jeton_session')
);

select 'dynamic' as component, sqlpage.run_sql('common_header.sql') as properties;

-- ------------------------------------------------------------------
-- Identifiants résolus UNE SEULE FOIS (au lieu d'une sous-requête par ligne et par colonne).
-- LIKE est insensible à la casse pour les lettres ASCII : 'baptême' = 'Baptême'.
-- Un libellé introuvable donne NULL : la colonne correspondante reste simplement vide/à 0.
-- ORDER BY ... LIMIT 1 : si plusieurs libellés correspondent, le résultat est déterministe
-- (et chaque personne n'apparaît plus qu'une fois : plus besoin de DISTINCT).
-- ------------------------------------------------------------------
SET idsection = sqlpage.cookie('IdSection');

SET s_bapteme      = (SELECT IdSacrement FROM Sacrement WHERE NomSacrement LIKE 'baptême'         ORDER BY IdSacrement LIMIT 1);
SET s_confirmation = (SELECT IdSacrement FROM Sacrement WHERE NomSacrement LIKE 'confirmation'    ORDER BY IdSacrement LIMIT 1);
SET s_eucharistie  = (SELECT IdSacrement FROM Sacrement WHERE NomSacrement LIKE 'eucharistie'     ORDER BY IdSacrement LIMIT 1);
SET s_reprise      = (SELECT IdSacrement FROM Sacrement WHERE NomSacrement LIKE 'Reprise%'        ORDER BY IdSacrement LIMIT 1);
SET s_geste        = (SELECT IdSacrement FROM Sacrement WHERE NomSacrement LIKE 'Réintroduction%' ORDER BY IdSacrement LIMIT 1);

-- Formalités de la section courante (plus de IdSection = 1 codé en dur)
SET f_parrain   = (SELECT IdFormalite FROM Formalite WHERE IdSection = $idsection AND NomFormalite LIKE '%parrain%'   ORDER BY IdFormalite LIMIT 1);
SET f_bapteme   = (SELECT IdFormalite FROM Formalite WHERE IdSection = $idsection AND NomFormalite LIKE '%baptême%'  ORDER BY IdFormalite LIMIT 1);
SET f_naissance = (SELECT IdFormalite FROM Formalite WHERE IdSection = $idsection AND NomFormalite LIKE '%naissance%' ORDER BY IdFormalite LIMIT 1);
SET f_eveque    = (SELECT IdFormalite FROM Formalite WHERE IdSection = $idsection AND NomFormalite LIKE '%vêque%'    ORDER BY IdFormalite LIMIT 1);

SELECT
    'text' as component,
    '
# Vue synthétique des participants
Téléchargez la liste des participants dans la section
    ' || (SELECT sec.NomSection FROM Section sec WHERE sec.IdSection = $idsection) as contents_md;

Select
    'csv' as component,
    'Télécharger la liste' As title,
    'f_participants_' || date('now') as filename,
    'file-download' as icon,
    'green' as color,
    ';' as separator,
    TRUE as bom;

select
    Personne.IdPersonne
    ,doy.NomDoyenne
    ,equ.libelleEquipe
    ,COALESCE(NULLIF(Personne.NomJfPersonne,''),Personne.NomPersonne) as Nom
    ,Personne.PrenomPersonne as Prénom
    ,COALESCE(NULLIF(Personne.NomPersonne,''),Personne.NomJfPersonne)  as "Nom d'usage"
    ,Personne.CourrielPersonne as Courriel
    ,Personne.TelephonePersonne as téléphone
    -- une colonne par sacrement demandé
    ,EXISTS(SELECT 1 FROM Demander d WHERE d.IdPersonne = Personne.IdPersonne AND d.IdSacrement = $s_bapteme)      AS demande_le_baptême
    ,EXISTS(SELECT 1 FROM Demander d WHERE d.IdPersonne = Personne.IdPersonne AND d.IdSacrement = $s_confirmation) AS demande_la_confirmation
    ,EXISTS(SELECT 1 FROM Demander d WHERE d.IdPersonne = Personne.IdPersonne AND d.IdSacrement = $s_eucharistie)  AS demande_l_eucharistie
    ,EXISTS(SELECT 1 FROM Demander d WHERE d.IdPersonne = Personne.IdPersonne AND d.IdSacrement = $s_reprise)      AS demande_reprise_vie
    ,EXISTS(SELECT 1 FROM Demander d WHERE d.IdPersonne = Personne.IdPersonne AND d.IdSacrement = $s_geste)        AS demande_geste_évêque
    -- une colonne par formalité : commentaire s'il existe, sinon 1 (remplie) ou 0 (manquante)
    ,COALESCE(NULLIF(r_parrain.CommentaireFormalite,''),   r_parrain.IdFormalite   > 0, 0) as parrain
    ,COALESCE(NULLIF(r_bapteme.CommentaireFormalite,''),   r_bapteme.IdFormalite   > 0, 0) as "certificat de baptême"
    ,COALESCE(NULLIF(r_naissance.CommentaireFormalite,''), r_naissance.IdFormalite > 0, 0) as "acte de naissance"
    ,COALESCE(NULLIF(r_eveque.CommentaireFormalite,''),    r_eveque.IdFormalite    > 0, 0) as "lettre à l'évêque"
    ,sper.titre as 'état'
FROM Personne
JOIN Status_Personne sper ON sper.IdPersonne = Personne.IdPersonne
LEFT JOIN Equipe  equ ON equ.IdEquipe  = Personne.IdEquipe
LEFT JOIN Doyenne doy ON doy.IdDoyenne = equ.IdDoyenne
LEFT JOIN Remplir r_parrain   ON r_parrain.IdPersonne   = Personne.IdPersonne AND r_parrain.IdFormalite   = $f_parrain
LEFT JOIN Remplir r_bapteme   ON r_bapteme.IdPersonne   = Personne.IdPersonne AND r_bapteme.IdFormalite   = $f_bapteme
LEFT JOIN Remplir r_naissance ON r_naissance.IdPersonne = Personne.IdPersonne AND r_naissance.IdFormalite = $f_naissance
LEFT JOIN Remplir r_eveque    ON r_eveque.IdPersonne    = Personne.IdPersonne AND r_eveque.IdFormalite    = $f_eveque
WHERE Personne.IdSection = $idsection
AND cast(Personne.IdPromotion as text) = sqlpage.cookie('IdPromotion')
AND (
    EXISTS ( SELECT 1 FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session') AND IdDoyenne IS NULL ) -- admin
    OR equ.IdDoyenne = ( SELECT IdDoyenne FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session') )  -- responsable local
);


select
    'table' as component,
    'Nom' as markdown,
    TRUE    as sort,
    'Liste des participants dans la section ' || (SELECT sec.NomSection FROM Section sec WHERE sec.IdSection = $idsection) as description,
    TRUE    as search;
select
    '[' || COALESCE(NULLIF(Personne.NomPersonne,''),Personne.NomJfPersonne,'') ||'](../detail.sql?id=' || Personne.IdPersonne || ')'  as Nom
    ,Personne.PrenomPersonne as Prénom
    ,Personne.CourrielPersonne as Courriel
    ,r_parrain.CommentaireFormalite as parrain
    ,equ.LibelleEquipe as équipe
    ,r_bapteme.CommentaireFormalite as "certificat de baptême"
    ,(
        SELECT libelle
        FROM (
            SELECT ven.codeType_evenement
            ,CASE ven.codeType_evenement
                    WHEN 'ACCUE' THEN 'Accueilli'
                    WHEN 'ENTRE' THEN 'Catéchumène'
                    WHEN 'APDEC' THEN 'Catéchumène'
                    WHEN 'SCRMT' THEN 'Néophyte'
                    ELSE ''
            END libelle
            ,CASE ven.codeType_evenement
                    WHEN 'ACCUE' THEN 1
                    WHEN 'ENTRE' THEN 2
                    WHEN 'APDEC' THEN 3
                    WHEN 'SCRMT' THEN 4
                    ELSE 0
            END ordre
            FROM Venir ven
            WHERE ven.IdPersonne = Personne.IdPersonne
           ORDER BY ordre desc
        )
        LIMIT 1
    ) AS 'Étape de cheminement'
FROM Personne
LEFT JOIN Equipe equ ON equ.IdEquipe = Personne.IdEquipe
LEFT JOIN Remplir r_parrain ON r_parrain.IdPersonne = Personne.IdPersonne AND r_parrain.IdFormalite = $f_parrain
LEFT JOIN Remplir r_bapteme ON r_bapteme.IdPersonne = Personne.IdPersonne AND r_bapteme.IdFormalite = $f_bapteme
WHERE Personne.IdSection = $idsection
AND cast(Personne.IdPromotion as text) = sqlpage.cookie('IdPromotion')
AND (
    EXISTS ( SELECT 1 FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session') AND IdDoyenne IS NULL ) -- admin
    OR equ.IdDoyenne = ( SELECT IdDoyenne FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session') )  -- responsable local
);
