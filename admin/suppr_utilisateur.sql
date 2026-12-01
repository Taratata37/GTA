-- Suppression définitive d'une personne : page de confirmation (GET), suppression au POST.
-- Les dépendances (Venir, Remplir, Demander) sont supprimées dans la même instruction DELETE
-- par le trigger trg_personne_suppr_dependances (migration 024) : l'opération est atomique.
DELETE FROM Personne
WHERE IdPersonne = CAST($IdPersonne AS INTEGER)
  AND :confirmer = 'oui';

-- Suppression effectuée, ou personne inexistante : retour à l'accueil
SELECT 'redirect' AS component, '../index.sql' AS link
WHERE :confirmer = 'oui'
   OR NOT EXISTS (SELECT 1 FROM Personne WHERE IdPersonne = CAST($IdPersonne AS INTEGER));

SELECT 'dynamic' AS component, sqlpage.run_sql('common_header.sql') AS properties;

SELECT
    'alert'                  AS component,
    'Suppression définitive' AS title,
    'Vous allez supprimer ' || per.PrenomPersonne || ' '
        || COALESCE(NULLIF(per.NomPersonne, ''), per.NomJfPersonne, '')
        || ' (n° ' || per.IdPersonne || ') ainsi que ses dépendances : '
        || (SELECT COUNT(*) FROM Venir    WHERE IdPersonne = per.IdPersonne) || ' présence(s), '
        || (SELECT COUNT(*) FROM Remplir  WHERE IdPersonne = per.IdPersonne) || ' formalité(s), '
        || (SELECT COUNT(*) FROM Demander WHERE IdPersonne = per.IdPersonne) || ' accompagnement(s). '
        || 'Cette opération est irrémédiable.' AS description,
    'alert-triangle'         AS icon,
    'red'                    AS color
FROM Personne per
WHERE per.IdPersonne = CAST($IdPersonne AS INTEGER);

SELECT
    'form'                                                          AS component,
    'suppr_utilisateur.sql?IdPersonne=' || CAST($IdPersonne AS INTEGER) AS action,
    '🗑️ Supprimer définitivement'                                   AS validate,
    'red'                                                           AS validate_color;
SELECT 'confirmer' AS name, 'hidden' AS type, 'oui' AS value;

SELECT 'button' AS component, 'center' AS justify;
SELECT
    'Annuler'                                              AS title,
    '../detail.sql?id=' || CAST($IdPersonne AS INTEGER)    AS link,
    'secondary'                                            AS color,
    'arrow-left'                                           AS icon;
