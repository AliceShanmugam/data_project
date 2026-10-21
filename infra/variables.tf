# variables.tf
# Toutes les valeurs configurables du projet. Rien n'est codé en dur dans main.tf.

variable "aws_region" {
  description = "Région AWS pour le bucket S3 (data lake)"
  type        = string
  default     = "eu-west-3" # Paris
}

variable "project_name" {
  description = "Nom du projet, utilisé comme préfixe pour nommer les ressources"
  type        = string
  default     = "retail-analytics"
}

variable "environment" {
  description = "Environnement (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "gcp_project_id" {
  description = "ID du projet GCP (à créer sur console.cloud.google.com avant de lancer terraform)"
  type        = string
}

variable "gcp_region" {
  description = "Région GCP pour le dataset BigQuery"
  type        = string
  default     = "europe-west1" # Belgique, proche de la France
}

variable "bigquery_dataset_id" {
  description = "Nom du dataset BigQuery (pas d'espaces ni de tirets, uniquement underscores)"
  type        = string
  default     = "retail_analytics"
}

variable "deploy_server" {
  description = "Crée la VM EC2 du pipeline (true uniquement en phase 6, false sinon pour ne rien payer)"
  type        = bool
  default     = false
}

variable "instance_type" {
  description = "Type de VM EC2 (t3.large = 2 vCPU, 8 Go de RAM, suffisant pour Airflow + Kafka + Spark)"
  type        = string
  default     = "t3.large"
}
