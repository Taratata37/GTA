-- pointage.sql : feuille PDF de pointage pour la section/promotion actives (cookies IdSection / IdPromotion)
SELECT 'redirect' AS component, '../login' AS link
WHERE NOT EXISTS (SELECT 1 FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session'));

-- Pas de section/promotion active : retour à l'accueil pour la choisir
SELECT 'redirect' AS component, '../index.sql?alerte=promotion' AS link
WHERE sqlpage.cookie('IdSection') IS NULL OR sqlpage.cookie('IdPromotion') IS NULL;

-- Périmètre : admin (session sans doyenné) = tout, sinon le doyenné de la session
SET admin = EXISTS (SELECT 1 FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session') AND IdDoyenne IS NULL);
SET iddoy = (SELECT IdDoyenne FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session'));

SELECT 'dynamic' AS component, sqlpage.run_sql('common_header.sql') AS properties;

SELECT 'pointage' AS component,
  (SELECT NomSection FROM Section WHERE IdSection = CAST(sqlpage.cookie('IdSection') AS INTEGER)) AS section,
  (SELECT NomPromotion FROM Promotion WHERE IdPromotion = CAST(sqlpage.cookie('IdPromotion') AS INTEGER)) AS promotion;


WITH cte AS (
  SELECT 'p' AS kind,
         per.IdPersonne AS id,
         COALESCE(NULLIF(per.NomPersonne, ''), per.NomJfPersonne, '') AS nom,
         COALESCE(per.PrenomPersonne, '') AS prenom,
         doy.NomDoyenne AS groupe,
         EXISTS (
           SELECT 1
           FROM Venir ven
           WHERE ven.IdPersonne = per.IdPersonne
         ) AS deja_venu
  FROM Personne per
  LEFT JOIN Equipe  equ ON equ.IdEquipe  = per.IdEquipe
  LEFT JOIN Doyenne doy ON doy.IdDoyenne = equ.IdDoyenne
  WHERE CAST(per.IdSection   AS TEXT) = sqlpage.cookie('IdSection')
    AND CAST(per.IdPromotion AS TEXT) = sqlpage.cookie('IdPromotion')
    AND ($admin = '1' OR equ.IdDoyenne = CAST($iddoy AS INTEGER))
)
SELECT cte.kind, cte.id, cte.nom, cte.prenom, cte.groupe, cte.deja_venu,
       GROUP_CONCAT(sac.NomSacrement, ', ') AS accompagnement
FROM cte
LEFT JOIN Demander  dem ON dem.IdPersonne  = cte.id
LEFT JOIN Sacrement sac ON sac.IdSacrement = dem.IdSacrement
GROUP BY cte.kind, cte.id, cte.nom, cte.prenom, cte.groupe, cte.deja_venu
ORDER BY cte.deja_venu DESC,
         upper(cte.nom),
         upper(cte.prenom);