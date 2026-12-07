resource "helm_release" "metrics_server_release" {
  name       = "metrics-server"
  repository = "https://kubernetes-sigs.github.io/metrics-server/"
  chart      = "metrics-server"
  version    = local.chart_version
  namespace  = "kube-system"

  atomic  = true
  wait    = true
  timeout = 600

  values = [
    yamlencode({
      replicas = var.replica_count

      apiService = {
        insecureSkipTLSVerify = false
      }

      tls = {
        type = "helm"
      }

      nodeSelector = {
        workload = "system"
      }

      tolerations = [
        {
          key      = "CriticalAddonsOnly"
          operator = "Equal"
          value    = "true"
          effect   = "NoSchedule"
        }
      ]

      resources = {
        requests = {
          cpu    = "100m"
          memory = "200Mi"
        }

        limits = {
          memory = "256Mi"
        }
      }

      podDisruptionBudget = {
        enabled      = var.replica_count > 1
        minAvailable = 1
      }

      topologySpreadConstraints = var.replica_count > 1 ? [
        {
          maxSkew           = 1
          topologyKey       = "kubernetes.io/hostname"
          whenUnsatisfiable = "DoNotSchedule"

          labelSelector = {
            matchLabels = {
              "app.kubernetes.io/name" = "metrics-server"
            }
          }
        }
      ] : []
    })
  ]
}