resource "aws_rds_cluster" "aurora" {
  count                  = var.use_aurora ? 1 : 0
  cluster_identifier     = "final-aurora"
  engine                 = "aurora-postgresql"
  database_name          = var.db_name
  master_username        = var.db_username
  master_password        = var.db_password
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.db.id]
  skip_final_snapshot    = true
}

resource "aws_rds_cluster_instance" "aurora" {
  count              = var.use_aurora ? 1 : 0
  identifier         = "final-aurora-1"
  cluster_identifier = aws_rds_cluster.aurora[0].id
  instance_class     = "db.t3.medium"
  engine             = aws_rds_cluster.aurora[0].engine
}
