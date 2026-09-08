# Roadmap — Projet Data Engineer "Real-Time Retail Analytics Pipeline"

## Objectif

Construire un pipeline data end-to-end (batch + streaming) qui comble les écarts entre ton profil actuel (ML/AI Engineer avec bases data) et les compétences les plus demandées pour un poste de Data Engineer en 2026. Le projet est pensé pour être publié sur GitHub comme pièce de portfolio.

## Idée de projet

**"Real-Time Retail Analytics Pipeline"** — un pipeline qui ingère des données de vente e-commerce (simulées ou via une API publique type Kaggle/Fake Store API), les traite en batch et en streaming, les modélise dans un data warehouse cloud, et expose un dashboard analytique.

Ce use case est volontairement proche de ton expérience Rakuten (classification produits) et Tekkare (pipelines ETL santé) : tu peux réutiliser du vocabulaire métier que tu maîtrises déjà, ce qui facilite la rédaction du CV/README ensuite.

## Stack ciblée (comble les gaps identifiés)

| Catégorie | Techno | Rôle dans le projet |
|---|---|---|
| Ingestion batch | Airbyte ou dlt (open source) | Extraire les données source (API, CSV) vers le data lake |
| Streaming temps réel | Apache Kafka | Simuler un flux d'événements de vente en continu |
| Traitement distribué | Apache Spark (PySpark) | Nettoyage, agrégations à grande échelle |
| Stockage / Data Lake | AWS S3 (déjà connu) + format Parquet | Zone raw/staging |
| Data Warehouse cloud | Snowflake ou BigQuery (free tier) | Zone analytics |
| Transformation analytique | dbt Core | Modèles staging → intermediate → mart, tests de données, doc auto |
| Orchestration | Airflow (déjà connu) ou Dagster | Enchaîner ingestion → Spark → dbt |
| Qualité des données | Great Expectations | Validation de schéma et de cohérence en pipeline |
| Conteneurisation | Docker (déjà connu) | Packager chaque service |
| Orchestration de conteneurs | Kubernetes (Minikube en local) | Déployer les services (Kafka, Airflow, etc.) |
| Infra as Code | Terraform | Provisionner le bucket S3, le warehouse, les rôles IAM |
| CI/CD | GitHub Actions | Tests automatiques, lint, déploiement dbt |
| Monitoring | Prometheus + Grafana (option) | Observabilité du pipeline |
| BI | Metabase ou Power BI (option) | Restitution finale |

## Roadmap en 6 phases (environ 8 à 10 semaines à temps partiel)

### Phase 1 — Fondations & Infra as Code (semaine 1)
- Mettre en place le repo GitHub avec structure claire (`/ingestion`, `/transform`, `/orchestration`, `/infra`)
- Écrire les scripts Terraform pour provisionner : bucket S3, warehouse Snowflake/BigQuery, rôles IAM
- Livrable : infra reproductible en une commande `terraform apply`

**Ressources d'apprentissage :**
- HashiCorp Developer — Terraform Tutorials (officiel, gratuit, interactif) : https://developer.hashicorp.com/terraform/tutorials
- Terraform Associate certification path (cadre structurant, même sans passer l'examen) : https://developer.hashicorp.com/terraform/tutorials/certification-associate-tutorials
- Google Cloud Skills Boost — "Getting Started with Terraform for Google Cloud" (si tu pars sur GCP)

### Phase 2 — Ingestion batch (semaine 2)
- Connecter une source (Fake Store API ou dataset Kaggle e-commerce) via Airbyte ou dlt
- Charger les données brutes en Parquet dans S3 (zone raw)
- Livrable : pipeline d'ingestion batch fonctionnel, versionné

**Ressources d'apprentissage :**
- Airbyte Quickstart (docs officielles, tutoriel local via Docker) : https://docs.airbyte.com/using-airbyte/getting-started/
- dlt (data load tool) — Getting Started, très orienté Python pur : https://dlthub.com/docs/getting-started
- Chaîne YouTube "Data with Baraa" : bon complément vidéo sur les deux outils

### Phase 3 — Ingestion streaming (semaines 3-4)
- Déployer Kafka (via Docker Compose puis Kubernetes/Minikube)
- Simuler un producteur d'événements (ventes en temps réel, script Python)
- Écrire un consommateur qui persiste les événements dans S3/warehouse
- Livrable : flux Kafka producteur/consommateur documenté avec schéma d'événement

**Ressources d'apprentissage :**
- Confluent Developer — cours gratuits "Apache Kafka 101" et "Kafka Streams 101" (par les créateurs de Kafka) : https://developer.confluent.io/
- Kafka Quickstart officiel : https://kafka.apache.org/quickstart
- Kubernetes.io — "Learn Kubernetes Basics" (interactif dans le navigateur, sans installation) : https://kubernetes.io/docs/tutorials/kubernetes-basics/
- Minikube — Get Started (une fois les bases K8s comprises) : https://minikube.sigs.k8s.io/docs/start/

### Phase 4 — Traitement distribué & qualité (semaine 5)
- Écrire des jobs PySpark pour nettoyer/agréger les données raw → staging
- Intégrer Great Expectations pour valider les données à chaque étape (types, valeurs nulles, unicité)
- Livrable : jobs Spark testés + rapport de qualité de données

**Ressources d'apprentissage :**
- Spark by Examples — tutoriels PySpark concrets : https://sparkbyexamples.com/pyspark-tutorial/
- Databricks Community Edition + Databricks Academy "Apache Spark Programming" (environnement gratuit clé en main, pas d'install locale) : https://www.databricks.com/learn
- Great Expectations — Getting Started guide (officiel) : https://docs.greatexpectations.io/docs/tutorials/quickstart/

### Phase 5 — Modélisation analytique avec dbt (semaine 6-7)
- Construire les modèles dbt : `staging` → `intermediate` → `marts` (ex : ventes par produit/région/jour)
- Ajouter les tests dbt (unicité, not null, relations) et la documentation auto-générée
- Livrable : schéma en étoile documenté dans le warehouse, `dbt docs` publié

**Ressources d'apprentissage :**
- dbt Learn — cours officiel gratuit "dbt Fundamentals" (~4h, incontournable) : https://learn.getdbt.com/
- dbt Labs YouTube — démos concrètes de modélisation staging/marts
- Projet exemple officiel "Jaffle Shop" (dbt-labs/jaffle-shop sur GitHub) à cloner puis adapter à ton use case retail

### Phase 6 — Orchestration, CI/CD & restitution (semaine 8)
- Orchestrer tout le pipeline avec Airflow (DAG : ingestion → Spark → dbt → tests)
- Mettre en place GitHub Actions : lint, tests automatiques, déploiement dbt sur push
- Brancher un dashboard Metabase/Power BI sur les marts dbt
- Rédiger un README complet (architecture, schéma, choix techniques, comment lancer le projet)
- Livrable final : projet complet publiable sur GitHub avec diagramme d'architecture

**Ressources d'apprentissage :**
- Astronomer Academy — "Airflow 101" (gratuit, va au-delà de la doc officielle) : https://academy.astronomer.io/
- GitHub Actions — Quickstart (officiel, suffisant pour lint + tests + déploiement dbt) : https://docs.github.com/actions/quickstart
- Metabase — Getting Started (installation Docker en 5 minutes) : https://www.metabase.com/docs/latest/getting-started

## Conseils pour le GitHub

- Un schéma d'architecture clair dans le README (tu peux le faire en excalidraw ou draw.io)
- Un dossier `/docs` avec les décisions techniques (pourquoi Kafka, pourquoi dbt vs SQL brut, etc.)
- Des badges CI/CD (GitHub Actions) visibles en haut du README
- Mentionner explicitement le lien avec ton expérience pro (pipelines ETL santé, schémas en étoile) dans la présentation du projet, pour montrer la continuité de compétences

## Priorisation si tu manques de temps

Si tu dois choisir un sous-ensemble prioritaire pour matcher un maximum d'offres rapidement, l'ordre d'impact est : **dbt > Spark/PySpark > Kafka > Terraform > Kubernetes**. SQL et Python couvrent déjà une grande partie des entretiens techniques, donc dbt (qui est du SQL structuré) est le gain le plus rapide.

## Conseil transverse sur l'apprentissage

Pour Kafka, Spark et dbt en particulier, il vaut mieux suivre le cours officiel en entier une fois avant de se lancer dans l'implémentation sur le projet — ce sont des outils où comprendre les concepts (offsets Kafka, lazy evaluation Spark, DAG de dépendances dbt) évite beaucoup de temps perdu à déboguer sans comprendre pourquoi.
