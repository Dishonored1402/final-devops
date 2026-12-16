output "argocd_namespace" { value = helm_release.argo_cd.namespace }
output "admin_password_command" {
  value = "kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath=\"{.data.password}\" | base64 -d"
}
