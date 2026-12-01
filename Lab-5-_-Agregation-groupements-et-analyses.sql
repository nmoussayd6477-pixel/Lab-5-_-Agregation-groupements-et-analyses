-- Lab 5 : Agrégation, groupements et analyses 
DROP DATABASE IF EXISTS bibliotheque;
CREATE DATABASE bibliotheque;
USE bibliotheque;

CREATE TABLE AUTEUR (
    id INT PRIMARY KEY,
    nom VARCHAR(100)
);

CREATE TABLE OUVRAGE (
    id INT PRIMARY KEY,
    titre VARCHAR(200),
    disponible BOOLEAN,
    annee_publication INT,
    categorie VARCHAR(100)
);

CREATE TABLE AUTEUR_OUVRAGE (
    id_auteur INT,
    id_ouvrage INT,
    PRIMARY KEY (id_auteur, id_ouvrage),
    FOREIGN KEY (id_auteur) REFERENCES AUTEUR(id),
    FOREIGN KEY (id_ouvrage) REFERENCES OUVRAGE(id)
);

CREATE TABLE MEMBRE (
    id INT PRIMARY KEY,
    nom VARCHAR(100),
    date_inscription DATE
);

CREATE TABLE EMPRUNT (
    id INT PRIMARY KEY,
    id_membre INT,
    id_ouvrage INT,
    date_emprunt DATE,
    date_retour DATE,
    FOREIGN KEY (id_membre) REFERENCES MEMBRE(id),
    FOREIGN KEY (id_ouvrage) REFERENCES OUVRAGE(id)
);

-- Exemple de données de l'énoncé (avec insertion des membres 101 et 102 pour la clé étrangère)
INSERT INTO MEMBRE (id, nom, date_inscription) VALUES (101, 'Membre 101', '2023-01-01'), (102, 'Membre 102', '2023-01-01');
INSERT INTO AUTEUR (id, nom) VALUES (1, 'Victor Hugo'), (2, 'Jules Verne');
INSERT INTO OUVRAGE (id, titre, disponible, annee_publication) VALUES 
  (1, 'Les Misérables', TRUE, 1862), 
  (2, 'Le Tour du monde en 80 jours', FALSE, 1873);
INSERT INTO AUTEUR_OUVRAGE (id_auteur, id_ouvrage) VALUES (1, 1), (2, 2);
INSERT INTO EMPRUNT (id, id_membre, id_ouvrage, date_emprunt, date_retour) VALUES 
  (1, 101, 1, '2023-01-15', '2023-02-15'),
  (2, 102, 2, '2023-01-20', NULL); -- Emprunt en cours

SHOW TABLES
-- 1. COUNT()
-- Compte tous les emprunts
SELECT COUNT(*) AS total_emprunts FROM EMPRUNT;

-- Compte uniquement les emprunts avec une date de retour non nulle
SELECT COUNT(date_retour) AS emprunts_retournes FROM EMPRUNT;

-- 2. SUM()
-- Exemple fictif : somme des retards (en jours) si une colonne 'delai' existait
SELECT SUM(delai) AS total_jours_retard FROM EMPRUNT;

-- 3. AVG()
-- Année moyenne de publication des ouvrages
SELECT AVG(annee_publication) AS annee_moyenne FROM OUVRAGE;

-- 4. MIN() et MAX()
SELECT MIN(annee_publication) AS annee_min, MAX(annee_publication) AS annee_max
FROM OUVRAGE; 

-- Exemple concret : Nombre d'ouvrages par auteur
SELECT a.nom AS auteur, COUNT(o.id) AS nombre_ouvrages
FROM AUTEUR a
JOIN AUTEUR_OUVRAGE ao ON a.id = ao.id_auteur
JOIN OUVRAGE o ON ao.id_ouvrage = o.id
GROUP BY a.nom
ORDER BY nombre_ouvrages DESC; 

-- Exemple : Auteurs ayant écrit plus de 2 ouvrages
SELECT a.nom AS auteur, COUNT(o.id) AS nombre_ouvrages
FROM AUTEUR a
JOIN AUTEUR_OUVRAGE ao ON a.id = ao.id_auteur
JOIN OUVRAGE o ON ao.id_ouvrage = o.id
GROUP BY a.nom
HAVING COUNT(o.id) > 2
ORDER BY nombre_ouvrages DESC;

-- Combinaison WHERE et HAVING
-- Membres ayant emprunté plus de 3 ouvrages disponibles actuellement
SELECT m.nom AS membre, COUNT(e.id) AS nb_emprunts
FROM MEMBRE m
JOIN EMPRUNT e ON m.id = e.id_membre
JOIN OUVRAGE o ON e.id_ouvrage = o.id
WHERE o.disponible = TRUE
GROUP BY m.nom
HAVING COUNT(e.id) > 3;

-- Exemple : Rapport d'activité mensuelle
SELECT 
  EXTRACT(YEAR FROM e.date_emprunt) AS annee,
  EXTRACT(MONTH FROM e.date_emprunt) AS mois,
  COUNT(*) AS nb_emprunts
FROM EMPRUNT e
GROUP BY 
  EXTRACT(YEAR FROM e.date_emprunt),
  EXTRACT(MONTH FROM e.date_emprunt)
ORDER BY annee, mois;

-- Exemple : Taux de disponibilité par catégorie d'ouvrage
SELECT 
  o.categorie,
  COUNT(*) AS total_ouvrages,
  SUM(CASE WHEN o.disponible THEN 1 ELSE 0 END) AS disponibles,
  ROUND(SUM(CASE WHEN o.disponible THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS taux_disponibilite
FROM OUVRAGE o
GROUP BY o.categorie
ORDER BY taux_disponibilite DESC;

-- Utilisation de CASE dans les agrégations
SELECT 
  m.nom AS membre,
  SUM(CASE WHEN e.date_retour IS NULL THEN 1 ELSE 0 END) AS emprunts_en_cours,
  SUM(CASE WHEN e.date_retour IS NOT NULL THEN 1 ELSE 0 END) AS emprunts_retournes
FROM MEMBRE m
JOIN EMPRUNT e ON m.id = e.id_membre
GROUP BY m.nom;

-- Exemple : Ouvrages empruntés plus souvent que la moyenne
SELECT 
  o.titre,
  COUNT(e.id) AS nb_emprunts
FROM OUVRAGE o
JOIN EMPRUNT e ON o.id = e.id_ouvrage
GROUP BY o.titre
HAVING COUNT(e.id) > (
  SELECT AVG(nb) FROM (
    SELECT COUNT(*) AS nb
    FROM EMPRUNT
    GROUP BY id_ouvrage
  ) AS stats
);

-- Exemple : Comparaison avec une valeur calculée
SELECT 
  m.nom,
  COUNT(e.id) AS nb_emprunts
FROM MEMBRE m
JOIN EMPRUNT e ON m.id = e.id_membre
GROUP BY m.nom
HAVING COUNT(e.id) > (
  SELECT COUNT(*) / COUNT(DISTINCT id_membre)
  FROM EMPRUNT
);

-- CTE (Common Table Expressions) pour la lisibilité
WITH stats_emprunts AS (
  SELECT 
    id_ouvrage,
    COUNT(*) AS nb_emprunts
  FROM EMPRUNT
  GROUP BY id_ouvrage
)
SELECT 
  o.titre,
  s.nb_emprunts
FROM stats_emprunts s
JOIN OUVRAGE o ON s.id_ouvrage = o.id
WHERE s.nb_emprunts > (SELECT AVG(nb_emprunts) FROM stats_emprunts)
ORDER BY s.nb_emprunts DESC;
-- 1. COUNT(DISTINCT)
-- Nombre de membres distincts ayant emprunté
SELECT COUNT(DISTINCT id_membre) AS nb_membres_actifs
FROM EMPRUNT;

-- 2. SUM et AVG avec conditions (via CASE)
SELECT 
  EXTRACT(YEAR FROM date_emprunt) AS annee,
  SUM(CASE WHEN date_retour IS NULL THEN 1 ELSE 0 END) AS non_retournes,
  AVG(CASE WHEN date_retour IS NOT NULL THEN 
      (date_retour - date_emprunt) 
    ELSE NULL END) AS duree_moyenne_retour
FROM EMPRUNT
GROUP BY EXTRACT(YEAR FROM date_emprunt);

-- 3. MIN et MAX sur des dates
SELECT 
  MIN(date_emprunt) AS premier_emprunt,
  MAX(date_emprunt) AS dernier_emprunt,
  (MAX(date_emprunt) - MIN(date_emprunt)) AS duree_activite_jours
FROM EMPRUNT;

-- 4. GROUPING SETS et CUBE (si supportés)
SELECT 
  categorie,
  annee_publication,
  COUNT(*) AS nb_ouvrages
FROM OUVRAGE
GROUP BY GROUPING SETS (
  (categorie),
  (annee_publication),
  (categorie, annee_publication),
  ()
); 

-- 1. COUNT(DISTINCT)
-- Nombre de membres distincts ayant emprunté
SELECT COUNT(DISTINCT id_membre) AS nb_membres_actifs
FROM EMPRUNT;

-- 2. SUM et AVG avec conditions (via CASE)
SELECT 
  EXTRACT(YEAR FROM date_emprunt) AS annee,
  SUM(CASE WHEN date_retour IS NULL THEN 1 ELSE 0 END) AS non_retournes,
  AVG(CASE WHEN date_retour IS NOT NULL THEN 
      (date_retour - date_emprunt) 
    ELSE NULL END) AS duree_moyenne_retour
FROM EMPRUNT
GROUP BY EXTRACT(YEAR FROM date_emprunt);

-- 3. MIN et MAX sur des dates
SELECT 
  MIN(date_emprunt) AS premier_emprunt,
  MAX(date_emprunt) AS dernier_emprunt,
  (MAX(date_emprunt) - MIN(date_emprunt)) AS duree_activite_jours
FROM EMPRUNT;

-- 4. GROUPING SETS et CUBE (si supportés)
SELECT 
  categorie,
  annee_publication,
  COUNT(*) AS nb_ouvrages
FROM OUVRAGE
GROUP BY GROUPING SETS (
  (categorie),
  (annee_publication),
  (categorie, annee_publication),
  ()
); 

-- Étape 2 : Construire la requête principale
SELECT 
  EXTRACT(YEAR FROM e.date_emprunt) AS annee,
  EXTRACT(MONTH FROM e.date_emprunt) AS mois,
  COUNT(*) AS nb_emprunts,
  COUNT(e.date_retour) AS nb_retours
FROM EMPRUNT e
WHERE EXTRACT(YEAR FROM e.date_emprunt) = 2023
GROUP BY 
  EXTRACT(YEAR FROM e.date_emprunt),
  EXTRACT(MONTH FROM e.date_emprunt)
ORDER BY annee, mois;

-- Étape 3 : Ajouter le taux de disponibilité
WITH disponibilite AS (
  SELECT 
    COUNT(*) AS total_ouvrages,
    SUM(CASE WHEN disponible THEN 1 ELSE 0 END) AS nb_disponibles
  FROM OUVRAGE
)
SELECT 
  EXTRACT(YEAR FROM e.date_emprunt) AS annee,
  EXTRACT(MONTH FROM e.date_emprunt) AS mois,
  COUNT(*) AS nb_emprunts,
  COUNT(e.date_retour) AS nb_retours,
  d.total_ouvrages,
  d.nb_disponibles,
  ROUND(d.nb_disponibles * 100.0 / d.total_ouvrages, 2) AS taux_disponibilite
FROM EMPRUNT e
CROSS JOIN disponibilite d
WHERE EXTRACT(YEAR FROM e.date_emprunt) = 2023
GROUP BY 
  EXTRACT(YEAR FROM e.date_emprunt),
  EXTRACT(MONTH FROM e.date_emprunt),
  d.total_ouvrages,
  d.nb_disponibles
ORDER BY annee, mois; 

-- Étape 1 : Filtrer sur la période
SELECT 
  m.nom AS membre,
  COUNT(e.id) AS nb_emprunts,
  SUM(CASE WHEN e.date_retour IS NOT NULL THEN 1 ELSE 0 END) AS nb_retours
FROM MEMBRE m
JOIN EMPRUNT e ON m.id = e.id_membre
WHERE e.date_emprunt >= CURRENT_DATE - INTERVAL '12 months'
GROUP BY m.nom;

-- Étape 2 : Calculer le taux de retour
SELECT 
  m.nom AS membre,
  COUNT(e.id) AS nb_emprunts,
  SUM(CASE WHEN e.date_retour IS NOT NULL THEN 1 ELSE 0 END) AS nb_retours,
  ROUND(
    SUM(CASE WHEN e.date_retour IS NOT NULL THEN 1 ELSE 0 END) * 100.0 / COUNT(e.id),
    2
  ) AS taux_retour
FROM MEMBRE m
JOIN EMPRUNT e ON m.id = e.id_membre
WHERE e.date_emprunt >= CURRENT_DATE - INTERVAL '12 months'
GROUP BY m.nom
HAVING COUNT(e.id) > 0;

-- Étape 3 : Limiter à 10 et trier
SELECT 
  m.nom AS membre,
  COUNT(e.id) AS nb_emprunts,
  SUM(CASE WHEN e.date_retour IS NOT NULL THEN 1 ELSE 0 END) AS nb_retours,
  ROUND(
    SUM(CASE WHEN e.date_retour IS NOT NULL THEN 1 ELSE 0 END) * 100.0 / COUNT(e.id),
    2
  ) AS taux_retour
FROM MEMBRE m
JOIN EMPRUNT e ON m.id = e.id_membre
WHERE e.date_emprunt >= CURRENT_DATE - INTERVAL '12 months'
GROUP BY m.nom
HAVING COUNT(e.id) > 0
ORDER BY nb_emprunts DESC
LIMIT 10;

-- Variante : Exclure les membres avec un taux de retour inférieur à 50%
SELECT 
  m.nom AS membre,
  COUNT(e.id) AS nb_emprunts,
  SUM(CASE WHEN e.date_retour IS NOT NULL THEN 1 ELSE 0 END) AS nb_retours,
  ROUND(
    SUM(CASE WHEN e.date_retour IS NOT NULL THEN 1 ELSE 0 END) * 100.0 / COUNT(e.id),
    2
  ) AS taux_retour
FROM MEMBRE m
JOIN EMPRUNT e ON m.id = e.id_membre
WHERE e.date_emprunt >= CURRENT_DATE - INTERVAL '12 months'
GROUP BY m.nom
HAVING COUNT(e.id) > 0 
   AND SUM(CASE WHEN e.date_retour IS NOT NULL THEN 1 ELSE 0 END) * 100.0 / COUNT(e.id) >= 50
ORDER BY nb_emprunts DESC
LIMIT 10; 

-- 1. Indexation stratégique
-- Index sur la date d'emprunt pour les filtres temporels
CREATE INDEX idx_emprunt_date ON EMPRUNT(date_emprunt);

-- Index composite pour les agrégations par membre et date
CREATE INDEX idx_emprunt_membre_date ON EMPRUNT(id_membre, date_emprunt);

-- 3. Utiliser EXPLAIN ANALYZE
EXPLAIN ANALYZE
SELECT m.nom, COUNT(e.id)
FROM MEMBRE m
JOIN EMPRUNT e ON m.id = e.id_membre
GROUP BY m.nom;

-- 4. Agrégations partielles
-- Étape 1 : Agréger par jour
WITH agr_jour AS (
  SELECT date_emprunt::DATE AS jour, COUNT(*) AS nb
  FROM EMPRUNT
  GROUP BY date_emprunt::DATE
)
-- Étape 2 : Agréger par mois
SELECT EXTRACT(MONTH FROM jour) AS mois, SUM(nb) AS total
FROM agr_jour
GROUP BY EXTRACT(MONTH FROM jour);  

-- Exemple : Impact des NULL sur la moyenne
-- Table temporaire pour l'exemple
CREATE TABLE test_null (valeur INT);
INSERT INTO test_null VALUES (10), (20), (NULL), (30);

SELECT 
  COUNT(*) AS total_lignes,       -- 4
  COUNT(valeur) AS non_null,      -- 3
  AVG(valeur) AS moyenne,         -- 20.0 (10+20+30)/3
  SUM(valeur) AS somme            -- 60
FROM test_null;

-- Utiliser COALESCE pour remplacer les NULL
-- Remplacer les NULL par 0 dans une somme
SELECT SUM(COALESCE(valeur, 0)) AS somme_sure
FROM test_null; -- Résultat : 60

-- Exemple réel : Durée moyenne d'emprunt
SELECT 
  AVG(CASE WHEN date_retour IS NOT NULL THEN 
      (date_retour - date_emprunt) 
    ELSE NULL END) AS duree_moyenne
FROM EMPRUNT;



