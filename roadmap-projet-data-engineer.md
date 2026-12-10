# Roadmap — Projet Data Engineer "Real-Time Retail Analytics Pipeline"

## Objectif

Construire un pipeline data end-to-end (batch + streaming), déployé sur un serveur cloud comme en entreprise, qui comble les écarts entre ton profil actuel (ML/AI Engineer avec bases data) et les compétences les plus demandées pour un poste de Data Engineer en 2026. Le projet est pensé pour être publié sur GitHub comme pièce de portfolio.

## Architecture cible

```mermaid
flowchart TD
    A[Source batch<br/>API, fichiers CSV] --> S
    B[Source streaming<br/>ventes simulées] --> S
    subgraph S[Serveur cloud : une VM EC2]
        K[Kafka] --> SP[Spark]
        SP --> D[dbt]
        AF[Airflow<br/>orchestre le tout]
    end
    S --> L[Data lake S3<br/>Parquet, AWS]
    S --> W[BigQuery<br/>entrepôt analytique, GCP]
    W --> M[Dashboard Metabase]
    T[Terraform + GitHub Actions] -. crée l'infra et déploie le code .-> S
```

## Principe de travail : local d'abord, serveur en phase 6

| Phases | Où ça tourne | Coût |
|---|---|---|
| 1 à 5 | En local (WSL) avec Docker Compose | Gratuit |
| 6 | Sur une VM EC2 créée par Terraform | ~0,10 €/h, uniquement pendant le déploiement |

Les conteneurs Docker sont les mêmes en local et sur le serveur : ce que tu construis en phases 1 à 5 est déployé tel quel en phase 6. La VM n'existe pas tant que `deploy_server = false` dans `terraform.tfvars`, donc rien n'est facturé pendant l'apprentissage. En phase 6, tu passes `deploy_server = true`, tu déploies, tu fais ta démo et tes captures d'écran pour le README, puis tu remets `false` : un `terraform apply` supprime la VM.

Le prix de la VM est une estimation à vérifier sur la page de tarifs AWS (instance `t3.large`, région `eu-west-3`). Le free tier (1 Go de RAM) est trop petit pour Airflow + Kafka + Spark.

## Identités cloud : qui a le droit de faire quoi

| Identité | Cloud | Rôle | Créée par |
|---|---|---|---|
| Ton utilisateur IAM | AWS | Exécute Terraform (crée l'infra) | Toi, dans la console AWS |
| Rôle IAM `pipeline-role` | AWS | Donne à la VM l'accès au bucket S3, sans aucune clé | Terraform |
| Service account `pipeline` | GCP | Permet à dbt/Airflow d'écrire dans BigQuery | Terraform |

Prérequis important : l'utilisateur IAM qui exécute Terraform doit pouvoir créer des buckets S3, des rôles IAM et des VM. Les permissions `AmazonS3FullAccess` seules ne suffisent pas. Pour ce projet personnel, attache à cet utilisateur : `AmazonS3FullAccess`, `IAMFullAccess` et `AmazonEC2FullAccess`. En entreprise, on restreindrait ces droits davantage.

## Stack ciblée (comble les gaps identifiés)

| Catégorie | Techno | Rôle dans le projet |
|---|---|---|
| Ingestion batch | dlt (open source) | Charger les données source (CSV Olist) vers le data lake |
| Streaming temps réel | Apache Kafka | Simuler un flux d'événements de vente en continu |
| Traitement distribué | Apache Spark (PySpark) | Nettoyage, agrégations à grande échelle |
| Stockage / Data Lake | AWS S3 + format Parquet | Zone raw/staging/curated |
| Data Warehouse cloud | BigQuery (free tier) | Zone analytics |
| Transformation analytique | dbt Core | Modèles staging → intermediate → mart, tests de données, doc auto |
| Orchestration | Airflow | Enchaîner ingestion → Spark → dbt |
| Qualité des données | Great Expectations | Validation de schéma et de cohérence en pipeline |
| Conteneurisation | Docker + Docker Compose | Packager et lancer chaque service, en local comme sur le serveur |
| Serveur | AWS EC2 + SSM Session Manager | Héberger le pipeline, accès sans port SSH ouvert |
| Infra as Code | Terraform | Provisionner S3, BigQuery, IAM, VM |
| CI/CD | GitHub Actions | Tests automatiques, lint, déploiement |
| BI | Metabase | Restitution finale |
| Bonus (optionnel) | Kubernetes (Minikube), Prometheus + Grafana | Pour aller plus loin, non nécessaire au déploiement sur VM |

## Roadmap en 6 phases

### Phase 1 — Fondations & Infra as Code (semaine 1)
- Mettre en place le repo GitHub avec structure claire (`/ingestion`, `/transform`, `/orchestration`, `/infra`)
- Écrire/appliquer le Terraform : bucket S3, dataset BigQuery, rôle IAM + instance profile, service account GCP (la VM, elle, reste désactivée avec `deploy_server = false`)
- Livrable : infra reproductible en une commande `terraform apply`

**Ressources d'apprentissage :**
- HashiCorp Developer — Terraform Tutorials (officiel, gratuit, interactif) : https://developer.hashicorp.com/terraform/tutorials
- Terraform Associate certification path (cadre structurant, même sans passer l'examen) : https://developer.hashicorp.com/terraform/tutorials/certification-associate-tutorials
- Google Cloud Skills Boost — "Getting Started with Terraform for Google Cloud"

### Phase 2 — Ingestion batch (semaine 2)
- Source choisie : dataset e-commerce Olist (Kaggle, 9 tables relationnelles : commandes, clients, produits, paiements...), idéal pour construire un schéma en étoile avec dbt en phase 5
- Outil choisi : dlt (bibliothèque Python, léger à installer, adapté à ton niveau Python). Airbyte reste une alternative à mentionner dans le README
- Charger les données brutes, sans nettoyage, en Parquet dans S3 (`s3://<bucket>/raw/olist/<table>/`)
- Livrable : script `ingestion/olist_to_s3.py` relançable sans créer de doublons, versionné sur GitHub (sans les données : dossier `data/` ignoré par Git)

**Ressources d'apprentissage :**
- Airbyte Quickstart (docs officielles, tutoriel local via Docker) : https://docs.airbyte.com/using-airbyte/getting-started/
- dlt (data load tool) — Getting Started, très orienté Python pur : https://dlthub.com/docs/getting-started
- Chaîne YouTube "Data with Baraa" : bon complément vidéo sur les deux outils

### Phase 3 — Ingestion streaming (semaines 3-4)
- Déployer Kafka avec Docker Compose
- Simuler un producteur d'événements (ventes en temps réel, script Python)
- Écrire un consommateur qui persiste les événements dans S3 (en Parquet) ou dans BigQuery
- Livrable : flux Kafka producteur/consommateur documenté avec schéma d'événement
- Optionnel : refaire tourner Kafka sur Kubernetes (Minikube) pour ajouter la compétence

**Ressources d'apprentissage :**
- Confluent Developer — cours gratuits "Apache Kafka 101" et "Kafka Streams 101" (par les créateurs de Kafka) : https://developer.confluent.io/
- Kafka Quickstart officiel : https://kafka.apache.org/quickstart
- Kubernetes.io — "Learn Kubernetes Basics" (optionnel, interactif dans le navigateur) : https://kubernetes.io/docs/tutorials/kubernetes-basics/
- Minikube — Get Started (optionnel) : https://minikube.sigs.k8s.io/docs/start/

### Phase 4 — Traitement distribué & qualité (semaine 5)
- Écrire des jobs PySpark pour nettoyer/agréger les données raw → staging
- Intégrer Great Expectations pour valider les données à chaque étape (types, valeurs nulles, unicité)
- Livrable : jobs Spark testés + rapport de qualité de données

**Ressources d'apprentissage :**
- Spark by Examples — tutoriels PySpark concrets : https://sparkbyexamples.com/pyspark-tutorial/
- Databricks Community Edition + Databricks Academy "Apache Spark Programming" (environnement gratuit clé en main, pas d'install locale) : https://www.databricks.com/learn
- Great Expectations — Getting Started guide (officiel) : https://docs.greatexpectations.io/docs/tutorials/quickstart/

### Phase 5 — Modélisation analytique avec dbt (semaines 6-7)
- Construire les modèles dbt : `staging` → `intermediate` → `marts` (ex : ventes par produit/région/jour)
- Ajouter les tests dbt (unicité, not null, relations) et la documentation auto-générée
- Livrable : schéma en étoile documenté dans le warehouse, `dbt docs` publié

**Ressources d'apprentissage :**
- dbt Learn — cours officiel gratuit "dbt Fundamentals" (~4h, incontournable) : https://learn.getdbt.com/
- dbt Labs YouTube — démos concrètes de modélisation staging/marts
- Projet exemple officiel "Jaffle Shop" (dbt-labs/jaffle-shop sur GitHub) à cloner puis adapter à ton use case retail

### Phase 6 — Orchestration, déploiement sur serveur, CI/CD & restitution (semaines 8-10)

Orchestration et restitution :
- Orchestrer tout le pipeline avec Airflow (DAG : ingestion → Spark → dbt → tests)
- Brancher un dashboard Metabase sur les marts dbt

Déploiement sur le serveur :
- Mettre `deploy_server = true` dans `terraform.tfvars`, puis `terraform apply` : crée la VM EC2 avec Docker préinstallé
- Se connecter à la VM sans SSH : console AWS > EC2 > Connect > Session Manager, ou la commande de l'output `ssm_connect_command`
- Cloner le repo sur la VM et lancer la stack avec `docker compose up -d`
- Vérifier que la VM écrit dans S3 sans clé (grâce au rôle IAM) et dans BigQuery (grâce au service account)
- Accéder aux interfaces web (Airflow, Metabase) par redirection de port SSM depuis ton PC, sans ouvrir de port au public
- Faire ta démo et tes captures d'écran, puis remettre `deploy_server = false` et `terraform apply` pour supprimer la VM

Amener la clé du service account GCP sur la VM est la partie délicate : pour ce projet, copie-la manuellement dans une session SSM vers un fichier hors du repo. Amélioration à mentionner dans le README : la stocker dans AWS Secrets Manager ou Parameter Store, ou utiliser Workload Identity Federation pour supprimer toute clé statique.

CI/CD et documentation :
- GitHub Actions : lint, tests automatiques (pytest, dbt test) à chaque push
- Rédiger un README complet (architecture, schéma, choix techniques, coûts, comment lancer le projet)
- Livrable final : projet complet publiable sur GitHub, avec diagramme d'architecture et preuve de déploiement sur serveur

**Ressources d'apprentissage :**
- Astronomer Academy — "Airflow 101" (gratuit, va au-delà de la doc officielle) : https://academy.astronomer.io/
- GitHub Actions — Quickstart (officiel, suffisant pour lint + tests) : https://docs.github.com/actions/quickstart
- Metabase — Getting Started (installation Docker en 5 minutes) : https://www.metabase.com/docs/latest/getting-started
- AWS Systems Manager — Session Manager (accès à la VM sans SSH) : https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager.html

## Estimation du temps

| Phase | Apprentissage | Construction | Total |
|---|---|---|---|
| 1. Infra as Code | 8-10h | 4-5h | ~14h |
| 2. Ingestion batch | 6-8h | 4-6h | ~12h |
| 3. Streaming | 12-15h | 12-15h | ~27h (~18h sans Kubernetes) |
| 4. Traitement distribué | 12-15h | 8-10h | ~23h |
| 5. Modélisation dbt | 8-10h | 12-15h | ~24h |
| 6. Orchestration, serveur, CI/CD | 8-10h | 22-27h | ~33h |

Total estimé : environ 130 heures (environ 120h sans Kubernetes). À 10h par semaine, compte 12 à 13 semaines.

## Coûts à prévoir

- BigQuery, S3, IAM, service accounts : gratuits dans les limites du free tier pour ce volume de données
- Dépôt de 25 € demandé par Google à l'ouverture de la facturation : remboursable à la fermeture du compte de facturation
- VM EC2 : uniquement pendant la phase 6, puis supprimée. Pense à vérifier dans la console AWS qu'aucune VM ne tourne après ta démo

## Conseils pour le GitHub

- Un schéma d'architecture clair dans le README (le diagramme Mermaid ci-dessus s'affiche directement sur GitHub)
- Un dossier `/docs` avec les décisions techniques (pourquoi Kafka, pourquoi dbt vs SQL brut, pourquoi une VM plutôt que Kubernetes, etc.)
- Des badges CI/CD (GitHub Actions) visibles en haut du README
- Mentionner explicitement le lien avec ton expérience pro (pipelines ETL santé, schémas en étoile) dans la présentation du projet, pour montrer la continuité de compétences
- Ne jamais committer `terraform.tfvars`, les fichiers `*.tfstate` ni aucune clé JSON

## Priorisation si tu manques de temps

L'ordre d'impact pour matcher un maximum d'offres rapidement est : **dbt > Spark/PySpark > Kafka > Terraform > Kubernetes**. SQL et Python couvrent déjà une grande partie des entretiens techniques, donc dbt (qui est du SQL structuré) est le gain le plus rapide. Kubernetes est la brique la plus sacrifiable, d'autant que le déploiement sur VM avec Docker Compose couvre déjà l'aspect "pipeline sur serveur".

## Conseil transverse sur l'apprentissage

Pour Kafka, Spark et dbt en particulier, il vaut mieux suivre le cours officiel en entier une fois avant de se lancer dans l'implémentation sur le projet. Ce sont des outils où comprendre les concepts (offsets Kafka, lazy evaluation Spark, DAG de dépendances dbt) évite beaucoup de temps perdu à déboguer sans comprendre pourquoi.