-- inscription_papier.sql : génère un formulaire d'inscription PDF à imprimer,
-- puis à scanner via scan_inscription.sql.
SELECT 'redirect' AS component, '../login' AS link
WHERE NOT EXISTS (SELECT 1 FROM v_sessions_valides WHERE jeton = sqlpage.cookie('jeton_session'));

-- Pas de section/promotion active : retour à l'accueil pour la choisir
SELECT 'redirect' AS component, '../index.sql?alerte=promotion' AS link
WHERE sqlpage.cookie('IdSection') IS NULL OR sqlpage.cookie('IdPromotion') IS NULL;

SELECT 'dynamic' AS component, sqlpage.run_sql('common_header.sql') AS properties;

-- Composant « inscription » (même dossier que le composant « pointage »)
SELECT 'inscription' AS component,
  (SELECT NomSection FROM Section WHERE IdSection = CAST(sqlpage.cookie('IdSection') AS INTEGER)) AS section,
  (SELECT NomPromotion FROM Promotion WHERE IdPromotion = CAST(sqlpage.cookie('IdPromotion') AS INTEGER)) AS promotion;

-- Sacrements proposables (case à cocher « accompagnement ») : chaque ligne
-- kind='s' donne un identifiant embarqué dans le QR de la feuille.
SELECT 's' AS kind, sac.IdSacrement AS id, sac.NomSacrement AS nom
FROM Sacrement sac
ORDER BY sac.NomSacrement;

-- Rappel du parcours
SELECT 'text' AS component,
  'Imprimez le formulaire, faites-le remplir (un caractère par case, bien détaché des parois), puis importez-le depuis [le scan d''inscription](scan_inscription.sql).' AS contents_md;