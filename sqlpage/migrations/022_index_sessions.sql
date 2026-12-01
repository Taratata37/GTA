-- v_sessions_valides est interrogée plusieurs fois par page : index sur le jeton.
-- L'index est "couvrant" (jeton, date_jeton, idDoyenne) : la vue est servie sans lire la table.
CREATE INDEX IF NOT EXISTS idx_session_connexion_jeton
    ON session_connexion (jeton, date_jeton, idDoyenne);
