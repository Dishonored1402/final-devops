resource "helm_release" "metrics_server" {
  name       = "metrics-server"
  repository = "https://kubernetes-sigs.github.io/metrics-server/"
  chart      = "metrics-server"
  namespace  = "kube-system"
}

resource "helm_release" "prometheus" {
  name             = "prometheus"
  repository       = "https://prometheus-community.github.io/helm-charts"
  chart            = "prometheus"
  namespace        = "monitoring"
  create_namespace = true
  timeout          = 900

  values = [yamlencode({
    alertmanager             = { enabled = false }
    "prometheus-pushgateway" = { enabled = false }
    server = {
      persistentVolume = {
        enabled      = true
        storageClass = "gp2"
        size         = "8Gi"
      }
    }
  })]
}

resource "helm_release" "grafana" {
  name       = "grafana"
  repository = "https://grafana.github.io/helm-charts"
  chart      = "grafana"
  namespace  = "monitoring"
  timeout    = 600

  set_sensitive {
    name  = "adminPassword"
    value = var.grafana_admin_password
  }

  values = [yamlencode({
    persistence = { enabled = false }
    datasources = {
      "datasources.yaml" = {
        apiVersion = 1
        datasources = [{
          name      = "Prometheus"
          type      = "prometheus"
          url       = "http://prometheus-server.monitoring.svc.cluster.local"
          access    = "proxy"
          isDefault = true
        }]
      }
    }
  })]

  depends_on = [helm_release.prometheus]
}
