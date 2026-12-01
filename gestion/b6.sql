-- b6.sql — Formulaire diocésain B6 « L'entrée en catéchuménat »
-- Usage : /b6.sql?id=42
-- Paramètre obligatoire : id = IdPersonne

SELECT 'http_header' AS component, 'text/html; charset=utf-8' AS value;


-- Récupération des données de la personne
SELECT 'dynamic' AS component, (
  WITH
    p AS (
      SELECT
        p.IdPersonne,
        p.PrenomPersonne,
        p.NomPersonne,
        p.NomJfPersonne,
        p.SexePersonne,
        p.DateinscriptionPersonne,
        p.RuePersonne,
        p.CpPersonne,
        p.VillePersonne,
        p.CourrielPersonne,
        p.TelephonePersonne,
        d.Nomdoyenne,
        e.LibelleEquipe,
        s.NomSection
      FROM Personne p
      LEFT JOIN Doyenne d ON d.IdDoyenne = p.IdDoyenne
      LEFT JOIN Equipe e  ON e.IdEquipe  = p.IdEquipe
      LEFT JOIN SECTION s ON s.IdSection = p.IdSection
      WHERE p.IdPersonne = $id
    ),
    accompagnateurs AS (
      SELECT GROUP_CONCAT(
        p2.PrenomPersonne || ' ' || p2.NomPersonne, ', '
      ) AS noms
      FROM Equipe eq
      JOIN Personne p2 ON p2.IdEquipe = eq.IdEquipe
      JOIN p ON p.LibelleEquipe = eq.LibelleEquipe
      WHERE p2.IdPersonne != $id
      LIMIT 1
    ),
    premiere_venue AS (
      SELECT MIN(v.Date) AS date_venue
      FROM Venir v
      WHERE v.IdPersonne = $id
    )
  SELECT json_object(
    'component', 'html',
    'html', '
<!DOCTYPE html>
<html lang="fr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Formulaire B6 — ' || COALESCE(p.PrenomPersonne,'') || ' ' || COALESCE(p.NomPersonne,'') || '</title>
<style>
  @page { size: A4; margin: 20mm 18mm 18mm 18mm; }
  @media print {
    .no-print { display: none !important; }
    body { margin: 0; }
    .page { box-shadow: none; border: none; padding: 0; max-width: 100%; }
  }
  * { box-sizing: border-box; }
  body { background: #f0f0f0; font-family: Arial, Helvetica, sans-serif; margin: 0; padding: 20px; }
  .no-print {
    text-align: center; margin-bottom: 20px;
  }
  .no-print button {
    background: #c0392b; color: white; border: none;
    padding: 10px 32px; font-size: 14px; cursor: pointer;
    border-radius: 4px; letter-spacing: 0.5px;
  }
  .no-print button:hover { background: #a93226; }
  .page {
    background: white;
    max-width: 680px;
    margin: 0 auto;
    padding: 28px 48px 36px;
    font-size: 13.5px;
    line-height: 1.6;
    color: #1a1a1a;
    box-shadow: 0 2px 12px rgba(0,0,0,0.12);
  }
  .form-ref { text-align: right; font-size: 12px; color: #333; margin-bottom: 10px; }
  .form-title { text-align: center; margin-bottom: 28px; }
  .form-title h1 {
    color: #c0392b; font-size: 20px; font-weight: bold;
    letter-spacing: 1px; text-transform: uppercase; margin: 0 0 4px;
  }
  .form-title h2 {
    color: #c0392b; font-size: 14px; font-weight: normal; margin: 0;
  }
  .field-line {
    display: flex; align-items: flex-end; margin-bottom: 13px; gap: 6px;
  }
  .field-line .label { white-space: nowrap; font-size: 13.5px; flex-shrink: 0; }
  .field-line .label b { font-weight: bold; }
  .uline {
    flex: 1; border: none; border-bottom: 1px solid #333;
    font-size: 13.5px; font-family: Arial, Helvetica, sans-serif;
    padding: 0 2px 1px; background: transparent; color: #1a1a1a;
    min-width: 40px; outline: none;
  }
  .uline-fixed {
    border: none; border-bottom: 1px solid #333;
    font-size: 13.5px; font-family: Arial, Helvetica, sans-serif;
    padding: 0 2px 1px; background: transparent; color: #1a1a1a;
    outline: none;
  }
  .uline.filled, .uline-fixed.filled { font-weight: 500; color: #1a1a1a; }
  .row-two { display: flex; gap: 16px; margin-bottom: 13px; align-items: flex-end; }
  .row-two .part { display: flex; align-items: flex-end; gap: 6px; }
  .row-two .part.grow { flex: 1; }
  .blank-line {
    border-bottom: 1px solid #333; height: 19px; margin-bottom: 10px;
  }
  .spacer { height: 14px; }
  .prose { font-size: 13.5px; margin: 12px 0 10px; line-height: 1.7; }
  .signatures {
    display: flex; justify-content: space-between;
    margin-top: 12px; gap: 24px;
  }
  .sig-block { flex: 1; }
  .sig-block .sig-label { font-size: 13px; margin-bottom: 60px; }
  .sig-bottom { margin-top: 6px; max-width: 220px; }
  .sig-bottom .sig-label { font-size: 13px; margin-bottom: 60px; }
  .footer {
    text-align: center; font-size: 9.5px; color: #888;
    margin-top: 28px; border-top: 0.5px solid #ddd; padding-top: 8px;
  }
</style>
</head>
<body>

<div class="page">

  <div class="form-ref">Form. B 6</div>

  <div class="form-title">
    <h1>L&rsquo;entrée en catéchuménat</h1>
    <h2>(Registre diocésain)</h2>
  </div>

  <div class="spacer"></div>

  <div class="row-two">
    <div class="part grow">
      <span class="label">Diocèse de</span>
      <input class="uline ' || CASE WHEN p.Nomdoyenne IS NOT NULL THEN 'filled' ELSE '' END || '"
             value="' || COALESCE(p.Nomdoyenne, '') || '">
    </div>
    <div class="part">
      <span class="label">Année</span>
      <input class="uline-fixed ' || CASE WHEN p.DateinscriptionPersonne IS NOT NULL THEN 'filled' ELSE '' END || '"
             style="width:90px;"
             value="' || COALESCE(SUBSTR(p.DateinscriptionPersonne,1,4), '') || '">
    </div>
  </div>

  <div class="row-two">
    <div class="part grow">
      <span class="label">Paroisse de</span>
      <input class="uline" value="">
    </div>
    <div class="part">
      <span class="label">Acte n°</span>
      <input class="uline-fixed" style="width:90px;" value="">
    </div>
  </div>

  <div class="spacer"></div>

  <div class="field-line">
    <span class="label">Le</span>
    <input class="uline ' || CASE WHEN pv.date_venue IS NOT NULL THEN 'filled' ELSE '' END || '"
           value="' || COALESCE(pv.date_venue, '') || '">
  </div>

  <div class="field-line">
    <span class="label">a été accueilli(e) dans la communauté chrétienne par moi</span>
    <input class="uline" value="">
  </div>

  <div class="blank-line"></div>

  <div class="spacer"></div>

  <div class="field-line">
    <span class="label"><b>Prénoms</b></span>
    <input class="uline ' || CASE WHEN p.PrenomPersonne IS NOT NULL THEN 'filled' ELSE '' END || '"
           value="' || COALESCE(p.PrenomPersonne, '') || '">
  </div>

  <div class="field-line">
    <span class="label"><b>NOM</b></span>
    <input class="uline ' || CASE WHEN p.NomPersonne IS NOT NULL THEN 'filled' ELSE '' END || '"
           value="' || COALESCE(
             p.NomPersonne ||
             CASE WHEN p.NomJfPersonne IS NOT NULL AND p.NomJfPersonne != ''
               THEN ' (née ' || p.NomJfPersonne || ')'
               ELSE '' END,
             '') || '">
  </div>

  <div class="row-two">
    <div class="part">
      <span class="label">né(e) le</span>
      <input class="uline-fixed" style="width:130px;" value="">
    </div>
    <div class="part grow">
      <span class="label">à</span>
      <input class="uline" value="">
    </div>
  </div>

  <div class="field-line">
    <span class="label">fils - fille de</span>
    <input class="uline" value="">
  </div>

  <div class="field-line">
    <span class="label">et de</span>
    <input class="uline" value="">
  </div>

  <div class="field-line">
    <span class="label">(éventuellement époux - épouse de)</span>
    <input class="uline" value="">
  </div>

  <div class="field-line">
    <span class="label">domicilié(e) à</span>
    <input class="uline ' || CASE WHEN p.RuePersonne IS NOT NULL THEN 'filled' ELSE '' END || '"
           value="' || COALESCE(
             NULLIF(TRIM(
               COALESCE(p.RuePersonne,'') || ' ' ||
               COALESCE(p.CpPersonne,'') || ' ' ||
               COALESCE(p.VillePersonne,'')), ''),
             '') || '">
  </div>

  <div class="field-line">
    <span class="label">en présence de membres du service diocésain du Catéchuménat&nbsp;:</span>
    <input class="uline" value="">
  </div>

  <div class="blank-line"></div>
  <div class="blank-line"></div>

  <div class="spacer"></div>

  <p class="prose">pour recevoir l&rsquo;éducation de la foi de l&rsquo;Église catholique et être acheminé(e) vers le Baptême.</p>

  <div class="field-line">
    <span class="label">Ses accompagnateurs seront</span>
    <input class="uline ' || CASE WHEN a.noms IS NOT NULL THEN 'filled' ELSE '' END || '"
           value="' || COALESCE(a.noms, '') || '">
  </div>

  <div class="blank-line"></div>
  <div class="blank-line"></div>

  <div class="spacer"></div>

  <p class="prose">Dans la foi et la joie du Christ, nous signons ensemble.</p>

  <div class="signatures">
    <div class="sig-block"><div class="sig-label">Le prêtre</div></div>
    <div class="sig-block"><div class="sig-label">Les accompagnateurs</div></div>
  </div>

  <div class="sig-bottom">
    <div class="sig-label">Le (la) catéchumène</div>
  </div>

  <div class="footer">
    
  </div>

</div>
</body>
</html>'
  ) AS properties
  FROM p, accompagnateurs a, premiere_venue pv
) AS properties;