-- scan-pointage.sql : date + évènement + feuille scannée -> table Venir
SELECT 'redirect' AS component, 'login' AS link
WHERE NOT EXISTS (SELECT 1 FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session'));

SET admin = EXISTS (SELECT 1 FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session') AND IdDoyenne IS NULL);
SET iddoy = (SELECT IdDoyenne FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session'));

-- Liste d'identifiants (JSON) issue du formulaire ; '[]' si absente ou invalide
SET ids_json = CASE WHEN json_valid('[' || :ids || ']') THEN '[' || :ids || ']' ELSE '[]' END;

-- Enregistrement (POST) : :ids = identifiants cochés séparés par des virgules, limités au périmètre de la session
INSERT OR IGNORE INTO Venir (IdPersonne, Date, codeType_evenement)
SELECT CAST(j.value AS INTEGER), :date, :evt
FROM json_each($ids_json) j
WHERE :date IS NOT NULL AND :date <> '' AND :evt IS NOT NULL AND :evt <> ''
  AND EXISTS (SELECT 1 FROM type_evenement t WHERE t.codeType_evenement = :evt)
  AND EXISTS (SELECT 1 FROM Personne p LEFT JOIN Equipe e ON e.IdEquipe = p.IdEquipe
              WHERE p.IdPersonne = CAST(j.value AS INTEGER)
                AND ($admin = '1' OR e.IdDoyenne = CAST($iddoy AS INTEGER)));

SELECT 'dynamic' AS component, sqlpage.run_sql('common_header.sql') AS properties;

-- Bilan réel : personnes du périmètre traitées / identifiants transmis
SELECT 'alert' AS component, 'success' AS color, 'check' AS icon,
  (SELECT COUNT(*) FROM json_each($ids_json) j
    WHERE EXISTS (SELECT 1 FROM Personne p LEFT JOIN Equipe e ON e.IdEquipe = p.IdEquipe
                  WHERE p.IdPersonne = CAST(j.value AS INTEGER)
                    AND ($admin = '1' OR e.IdDoyenne = CAST($iddoy AS INTEGER))))
  || ' présence(s) enregistrée(s) pour le ' || :date
  || ' (' || json_array_length($ids_json) || ' transmise(s) ; doublons déjà présents ignorés, personnes hors périmètre refusées)' AS title
WHERE json_array_length($ids_json) > 0
  AND :date IS NOT NULL AND :evt IS NOT NULL;

SELECT 'pointage' AS component, 1 AS scan;

-- Évènements
SELECT 'e' AS kind, codeType_evenement AS id, NomType_evenement AS nom, '' AS prenom, '' AS groupe
FROM type_evenement ORDER BY NomType_evenement;

-- Personnes du périmètre (colonnes nommées : indispensable pour que le template les reconnaisse)
SELECT 'p' AS kind,
       per.IdPersonne AS id,
       COALESCE(NULLIF(per.NomPersonne, ''), per.NomJfPersonne, '') AS nom,
       COALESCE(per.PrenomPersonne, '') AS prenom,
       COALESCE(doy.NomDoyenne, '') AS groupe
FROM Personne per
LEFT JOIN Equipe  equ ON equ.IdEquipe  = per.IdEquipe
LEFT JOIN Doyenne doy ON doy.IdDoyenne = equ.IdDoyenne
WHERE $admin = '1' OR equ.IdDoyenne = CAST($iddoy AS INTEGER);