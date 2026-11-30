-- Clés normalisées utilisées par inscription.sql pour détecter les doublons potentiels.
-- Toute modification de ces expressions doit être répercutée dans les SET "cle_*" de inscription.sql.
CREATE VIEW IF NOT EXISTS v_personne_cle AS
SELECT
    IdPersonne,
    -- téléphone sans séparateurs, +33 ramené à 0
    NULLIF(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(TelephonePersonne, ' ', ''), '.', ''), '-', ''), '/', ''), '+33', '0'), '') AS cle_tel,
    NULLIF(LOWER(TRIM(CourrielPersonne)), '')                                                                               AS cle_courriel,
    LOWER(TRIM(PrenomPersonne))                                                                                             AS cle_prenom,
    UPPER(TRIM(NomPersonne))                                                                                                AS cle_nom,
    UPPER(TRIM(NomJfPersonne))                                                                                              AS cle_nomjf
FROM Personne;