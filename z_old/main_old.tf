# main.tf
# Provisionne : le bucket S3 (data lake), le dataset BigQuery (data warehouse),
# et les rôles IAM nécessaires pour que le pipeline puisse écrire/lire ces ressources.

# ---------------------------------------------------------------------------
# 1. BUCKET S3 (data lake - zone raw/staging)
# ---------------------------------------------------------------------------

resource "aws_s3_bucket" "data_lake" {
  bucket = "${var.project_name}-${var.environment}-datalake"

  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

# Bloque tout accès public par défaut (bonne pratique de sécurité)
resource "aws_s3_bucket_public_access_block" "data_lake" {
  bucket = aws_s3_bucket.data_lake.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Versioning activé pour pouvoir revenir en arrière sur les données si besoin
resource "aws_s3_bucket_versioning" "data_lake" {
  bucket = aws_s3_bucket.data_lake.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Sous-dossiers logiques du data lake (raw, staging, curated)
resource "aws_s3_object" "folders" {
  for_each = toset(["raw/", "staging/", "curated/"])
  bucket   = aws_s3_bucket.data_lake.id
  key      = each.value
  content  = "" # objet vide, sert juste à créer le "dossier"
}

# ---------------------------------------------------------------------------
# 2. RÔLE IAM AWS (pour que le pipeline - ex: un job Airflow/Spark - accède à S3)
# ---------------------------------------------------------------------------

resource "aws_iam_role" "pipeline_role" {
  name = "${var.project_name}-pipeline-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com" # à adapter si tu exécutes depuis ECS/Lambda
        }
      }
    ]
  })

  tags = {
    Project = var.project_name
  }
}

# Politique IAM : accès limité au bucket du projet uniquement (principe du moindre privilège)
resource "aws_iam_policy" "s3_access" {
  name        = "${var.project_name}-s3-access"
  description = "Autorise le pipeline à lire/écrire uniquement dans le bucket du projet"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:ListBucket",
          "s3:DeleteObject"
        ]
        Resource = [
          aws_s3_bucket.data_lake.arn,
          "${aws_s3_bucket.data_lake.arn}/*"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "attach_s3_policy" {
  role       = aws_iam_role.pipeline_role.name
  policy_arn = aws_iam_policy.s3_access.arn
}

# ---------------------------------------------------------------------------
# 3. DATASET BIGQUERY (data warehouse - zone analytics pour dbt)
# ---------------------------------------------------------------------------

resource "google_bigquery_dataset" "analytics" {
  dataset_id  = var.bigquery_dataset_id
  location    = var.gcp_region
  description = "Dataset analytics pour le projet ${var.project_name} (staging + marts dbt)"

  labels = {
    project     = var.project_name
    environment = var.environment
  }
}

# ---------------------------------------------------------------------------
# 4. SERVICE ACCOUNT GCP (équivalent IAM côté Google, pour dbt/Airflow)
# ---------------------------------------------------------------------------

resource "google_service_account" "pipeline_sa" {
  account_id   = "${var.project_name}-pipeline"
  display_name = "Service account pipeline data ${var.project_name}"
}

# Rôle limité à l'édition de données dans BigQuery (pas admin complet du projet)
resource "google_project_iam_member" "bigquery_data_editor" {
  project = var.gcp_project_id
  role    = "roles/bigquery.dataEditor"
  member  = "serviceAccount:${google_service_account.pipeline_sa.email}"
}

# Rôle nécessaire pour lancer des jobs de requête BigQuery (utilisé par dbt)
resource "google_project_iam_member" "bigquery_job_user" {
  project = var.gcp_project_id
  role    = "roles/bigquery.jobUser"
  member  = "serviceAccount:${google_service_account.pipeline_sa.email}"
}

# Clé du service account, utilisée en local pour l'authentification dbt/Airflow
# ATTENTION : ce fichier contient un secret, il ne doit JAMAIS être commité sur Git
resource "google_service_account_key" "pipeline_sa_key" {
  service_account_id = google_service_account.pipeline_sa.name
}
