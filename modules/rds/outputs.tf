output "endpoint" {
  value = coalesce(
    one(aws_db_instance.postgres[*].address),
    one(aws_rds_cluster.aurora[*].endpoint)
  )
}
