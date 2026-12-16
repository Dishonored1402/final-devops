output "cluster_name" { value = aws_eks_cluster.main.name }

# depends_on: helm-модули стартуют только когда уже есть ноды и csi драйвер
output "cluster_endpoint" {
  value      = aws_eks_cluster.main.endpoint
  depends_on = [aws_eks_node_group.main, aws_eks_addon.ebs_csi]
}

output "cluster_ca" {
  value      = aws_eks_cluster.main.certificate_authority[0].data
  depends_on = [aws_eks_node_group.main, aws_eks_addon.ebs_csi]
}

output "oidc_provider_arn" { value = aws_iam_openid_connect_provider.eks.arn }
output "oidc_provider_url" { value = local.oidc_url }
