SELECT 'redirect' AS component, 'login' AS link
WHERE NOT EXISTS (
    SELECT 1
    FROM v_sessions_valides
    WHERE jeton = sqlpage.cookie('jeton_session')
);

SELECT 'redirect' AS component, 'index' AS link
WHERE NOT EXISTS (
    SELECT 1
    FROM v_sessions_valides scn
    LEFT JOIN Personne per ON per.IdPersonne = $id
    LEFT JOIN Equipe equ   ON equ.IdEquipe = per.IdEquipe
    WHERE scn.jeton = sqlpage.cookie('jeton_session')
    AND (
        scn.IdDoyenne IS NULL
        OR (
            equ.IdDoyenne = scn.IdDoyenne
            AND COALESCE($codeevt, :codeevt) IN ('ACCUE','ENTRE','APDEC','SCRMT')
            AND EXISTS (
                SELECT 1 FROM demander dem
                INNER JOIN Sacrement sac ON dem.IdSacrement = sac.IdSacrement
                WHERE dem.IdPersonne = $id AND sac.NomSacrement = 'Baptême'
            )
        )
    )
);

INSERT INTO Venir (idPersonne, date, codeType_evenement)
SELECT $id, DATE('now'), $codeevt
WHERE $id IS NOT NULL AND :dateevt is null
RETURNING 'redirect' AS component, 'detail.sql?id=' || $id AS link;

INSERT INTO Venir (idPersonne, date, codeType_evenement)
SELECT $id, :dateevt, COALESCE(:codeevt,$codeevt)
WHERE $id IS NOT NULL AND COALESCE(:codeevt,$codeevt) IS NOT NULL AND :dateevt IS NOT NULL
RETURNING 'redirect' AS component, 'detail.sql?id=' || $id AS link;