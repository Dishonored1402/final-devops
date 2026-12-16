resource "helm_release" "argo_cd" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  namespace        = "argocd"
  create_namespace = true
  timeout          = 900

  values = [file("${path.module}/values.yaml")]
}

# локальный чарт, который создаёт Application и Repository
resource "helm_release" "argo_apps" {
  name      = "argo-apps"
  chart     = "${path.module}/charts"
  namespace = "argocd"

  set {
    name  = "repo.url"
    value = var.repo_url
  }

  set {
    name  = "app.branch"
    value = var.repo_branch
  }

  depends_on = [helm_release.argo_cd]
}
