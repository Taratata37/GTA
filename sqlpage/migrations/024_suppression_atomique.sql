-- Suppression atomique : une seule instruction DELETE (donc une seule transaction implicite)
-- supprime la personne ET toutes ses dépendances. Évite les suppressions partielles
-- (formalités effacées mais personne conservée, lignes orphelines dans Venir / Demander).

-- DELETE FROM Personne  => supprime d'abord Venir, Remplir, Demander de la personne
CREATE TRIGGER IF NOT EXISTS trg_personne_suppr_dependances
BEFORE DELETE ON Personne
BEGIN
    DELETE FROM Venir    WHERE IdPersonne = OLD.IdPersonne;
    DELETE FROM Remplir  WHERE IdPersonne = OLD.IdPersonne;
    DELETE FROM Demander WHERE IdPersonne = OLD.IdPersonne;
END;

-- DELETE FROM PROMOTION => supprime d'abord les personnes de la promotion (qui déclenche le trigger ci-dessus)
CREATE TRIGGER IF NOT EXISTS trg_promotion_suppr_personnes
BEFORE DELETE ON PROMOTION
BEGIN
    DELETE FROM Personne WHERE IdPromotion = OLD.IdPromotion;
END;
