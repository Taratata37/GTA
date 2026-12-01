-- Le doyenné d'une personne est désormais porté par son équipe (Personne.IdEquipe -> Equipe.IdDoyenne).
-- La colonne Personne.IdDoyenne (conservée par la migration 014) est redondante et pouvait diverger.
ALTER TABLE Personne DROP COLUMN IdDoyenne;
