select 
    'form'            as component,
    'Enregistrer la participation à un évènement' AS title,
    'noter_presence.sql?id=' || $id as action;
SELECT 'prenom' as name,'Prénom' as label, FALSE as required,TRUE as disabled,
PrenomPersonne as value
FROM personne
WHERE IdPersonne = $id;
SELECT 'nom' as name,'Nom' as label, FALSE as required,TRUE as disabled,
COALESCE(NULLIF(NomPersonne,''),NomJFPersonne) as value
FROM personne
WHERE IdPersonne = $id;
select 
    'dateevt'    as name,
    'Date'       as label,
    'date'       as type,
    Date('now') as value;
SELECT 'codeevt' as name,
    'évènement' as label,
    'select' as type,
    TRUE     as searchable,
    FALSE    as multiple,
    TRUE as required,
    CASE WHEN $codeevt is not null THEN TRUE ELSE FALSE END as disabled,
    json_group_array(
        json_object(
            'label', tev.Nomtype_evenement,
            'value', tev.Codetype_evenement,
            'selected', t.codeevt is not null
        )
    ) as options
FROM type_evenement tev
LEFT JOIN 
(SELECT $codeevt AS codeevt) t ON t.codeevt = tev.Codetype_evenement
WHERE
    -- Admin : tous les évènements
    EXISTS (
        SELECT 1 FROM v_sessions_valides scn
        WHERE scn.jeton = sqlpage.cookie('jeton_session')
          AND scn.IdDoyenne IS NULL
    )
    OR
    -- Responsable de doyenné : les 4 étapes du baptême, si baptême demandé
    (
        tev.Codetype_evenement IN ('ACCUE','ENTRE','APDEC','SCRMT')
        AND EXISTS (
            SELECT 1
            FROM v_sessions_valides scn
            INNER JOIN Personne per ON per.IdPersonne = $id
            INNER JOIN Equipe equ   ON equ.IdEquipe = per.IdEquipe
            WHERE scn.jeton = sqlpage.cookie('jeton_session')
              AND equ.IdDoyenne = scn.IdDoyenne
        )
        AND EXISTS (
            SELECT 1
            FROM demander dem
            INNER JOIN Sacrement sac ON dem.IdSacrement = sac.IdSacrement
            WHERE dem.IdPersonne = $id AND sac.NomSacrement = 'Baptême'
        )
    );