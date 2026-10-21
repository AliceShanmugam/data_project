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
# 2. RÔLE IAM AWS (identité de la VM : lui donne accès à S3 sans aucune clé)
# ---------------------------------------------------------------------------

resource "aws_iam_role" "pipeline_role" {
  name = "${var.project_name}-pipeline-role"

  # Trust policy : seule une VM EC2 peut endosser ce rôle.
  # C'est cohérent avec l'architecture : le pipeline tourne sur la VM définie plus bas.
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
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

# Permet de se connecter à la VM via AWS Systems Manager (Session Manager) :
# aucun port SSH ouvert, aucune clé SSH à gérer.
resource "aws_iam_role_policy_attachment" "attach_ssm_policy" {
  role       = aws_iam_role.pipeline_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Un "instance profile" est le conteneur qui permet d'attacher un rôle IAM à une VM EC2
resource "aws_iam_instance_profile" "pipeline" {
  name = "${var.project_name}-pipeline-profile"
  role = aws_iam_role.pipeline_role.name
}

# ---------------------------------------------------------------------------
# 2bis. SERVEUR (VM EC2) qui exécute le pipeline : Airflow, Kafka, Spark, dbt
# Créé uniquement si deploy_server = true (phase 6 de la roadmap).
# Tant que deploy_server = false, aucune VM n'existe et rien n'est facturé.
# ---------------------------------------------------------------------------

# Dernière image Ubuntu 24.04 officielle (publiée par Canonical)
data "aws_ami" "ubuntu" {
  count       = var.deploy_server ? 1 : 0
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

resource "aws_instance" "pipeline_server" {
  count                = var.deploy_server ? 1 : 0
  ami                  = data.aws_ami.ubuntu[0].id
  instance_type        = var.instance_type
  iam_instance_profile = aws_iam_instance_profile.pipeline.name

  # Pas de security group personnalisé : la VM utilise celui par défaut du VPC,
  # qui n'autorise aucune connexion entrante depuis internet.
  # L'accès se fait uniquement via SSM (voir l'output ssm_connect_command).

  # IMDSv2 obligatoire (bonne pratique de sécurité AWS)
  metadata_options {
    http_tokens = "required"
  }

  root_block_device {
    volume_size = 30
    volume_type = "gp3"
    encrypted   = true
  }

  # Script exécuté au premier démarrage : installe Docker et git
  user_data_replace_on_change = true
  user_data                   = <<-EOF
    #!/bin/bash
    set -euxo pipefail
    apt-get update -y
    apt-get install -y ca-certificates curl git unzip
    curl -fsSL https://get.docker.com | sh
    usermod -aG docker ubuntu
  EOF

  tags = {
    Name        = "${var.project_name}-${var.environment}-server"
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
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

# Clé du service account, utilisée par dbt/Airflow (sur la VM) pour s'authentifier à BigQuery.
# Ce bloc de code ne contient aucun secret. Le secret n'existe qu'après `terraform apply`,
# dans terraform.tfstate (ignoré par Git) et dans l'output sensible gcp_service_account_key.
# Ne commite jamais le fichier JSON que tu en extrairas.
resource "google_service_account_key" "pipeline_sa_key" {
  service_account_id = google_service_account.pipeline_sa.name
}
