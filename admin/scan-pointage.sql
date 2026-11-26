-- scan-pointage.sql : date + évènement + feuille scannée -> table Venir
SELECT 'redirect' AS component, 'login' AS link
WHERE NOT EXISTS (SELECT 1 FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session'));

SET admin = EXISTS (SELECT 1 FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session') AND IdDoyenne IS NULL);
SET iddoy = (SELECT IdDoyenne FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session'));

-- Enregistrement (POST) : :ids = identifiants cochés séparés par des virgules, limités au périmètre de la session
INSERT OR IGNORE INTO Venir (IdPersonne, Date, codeType_evenement)
SELECT CAST(j.value AS INTEGER), :date, :evt
FROM json_each(CASE WHEN json_valid('[' || :ids || ']') THEN '[' || :ids || ']' ELSE '[]' END) j
WHERE :date IS NOT NULL AND :date <> '' AND :evt IS NOT NULL AND :evt <> ''
  AND EXISTS (SELECT 1 FROM type_evenement t WHERE t.codeType_evenement = :evt)
  AND EXISTS (SELECT 1 FROM Personne p LEFT JOIN Equipe e ON e.IdEquipe = p.IdEquipe
              WHERE p.IdPersonne = CAST(j.value AS INTEGER)
                AND ($admin = '1' OR e.IdDoyenne = CAST($iddoy AS INTEGER)));

SELECT 'dynamic' AS component, sqlpage.run_sql('common_header.sql') AS properties;

SELECT 'alert' AS component, 'success' AS color, 'check' AS icon,
  json_array_length('[' || :ids || ']') || ' présence(s) transmise(s) pour le ' || :date
  || ' (doublons et personnes hors périmètre ignorés)' AS title
WHERE :ids IS NOT NULL AND :ids <> '' AND json_valid('[' || :ids || ']')
  AND :date IS NOT NULL AND :evt IS NOT NULL;

SELECT 'pointage' AS component, 1 AS scan;

SELECT 'e' AS kind, codeType_evenement AS id, NomType_evenement AS nom, '' AS prenom, '' AS groupe
FROM type_evenement ORDER BY NomType_evenement;

SELECT 'p', per.IdPersonne, COALESCE(NULLIF(per.NomPersonne, ''), per.NomJfPersonne, ''),
       COALESCE(per.PrenomPersonne, ''), ''
FROM Personne per
LEFT JOIN Equipe equ ON equ.IdEquipe = per.IdEquipe
WHERE $admin = '1' OR equ.IdDoyenne = CAST($iddoy AS INTEGER);
