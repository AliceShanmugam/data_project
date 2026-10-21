# outputs.tf
# Valeurs affichées après un `terraform apply`, utiles pour configurer les
# outils suivants du pipeline (Airbyte, Spark, dbt, Airflow).

output "s3_bucket_name" {
  description = "Nom du bucket S3 (data lake)"
  value       = aws_s3_bucket.data_lake.bucket
}

output "s3_bucket_arn" {
  description = "ARN du bucket S3"
  value       = aws_s3_bucket.data_lake.arn
}

output "pipeline_iam_role_arn" {
  description = "ARN du rôle IAM AWS à utiliser pour le pipeline"
  value       = aws_iam_role.pipeline_role.arn
}

output "bigquery_dataset_id" {
  description = "ID du dataset BigQuery (data warehouse)"
  value       = google_bigquery_dataset.analytics.dataset_id
}

output "gcp_service_account_email" {
  description = "Email du service account GCP à utiliser pour dbt/Airflow"
  value       = google_service_account.pipeline_sa.email
}

output "gcp_service_account_key" {
  description = "Clé JSON du service account (base64), à décoder et sauvegarder en local, jamais sur Git"
  value       = google_service_account_key.pipeline_sa_key.private_key
  sensitive   = true
}
