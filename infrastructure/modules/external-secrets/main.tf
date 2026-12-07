resource "helm_release" "external_secrets_release" {
  name             = "external-secrets"
  repository       = "https://charts.external-secrets.io"
  chart            = "external-secrets"
  version          = local.chart_version
  namespace        = "external-secrets"
  create_namespace = true

  atomic  = true
  wait    = true
  timeout = 600

  values = [
    yamlencode({
      installCRDs = true

      replicaCount = var.replica_count
      leaderElect  = var.replica_count > 1

      global = {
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
      }

      serviceAccount = {
        create = true
        name   = "external-secrets"
      }

      rbac = {
        create                    = true
        serviceAccountTokenCreate = false
        aggregateToView           = false
        aggregateToEdit           = false
        aggregateToAdmin          = false
      }

      processClusterExternalSecret = false
      processClusterPushSecret     = false
      processClusterStore          = false
      processClusterGenerator      = false
      processPushSecret            = false
      processSecretStore           = true

      crds = {
        createClusterExternalSecret = false
        createClusterSecretStore    = false
        createClusterGenerator      = false
        createClusterPushSecret     = false
        createPushSecret            = false
        createSecretStore           = true
      }

      resources = {
        requests = {
          cpu    = "50m"
          memory = "128Mi"
        }

        limits = {
          memory = "256Mi"
        }
      }

      livenessProbe = {
        enabled = true
      }

      readinessProbe = {
        enabled = true
      }

      podDisruptionBudget = {
        enabled      = var.replica_count > 1
        minAvailable = 1
      }

      webhook = {
        create       = true
        replicaCount = var.replica_count

        resources = {
          requests = {
            cpu    = "25m"
            memory = "64Mi"
          }

          limits = {
            memory = "128Mi"
          }
        }

        podDisruptionBudget = {
          enabled      = var.replica_count > 1
          minAvailable = 1
        }
      }

      certController = {
        create       = true
        replicaCount = var.replica_count

        resources = {
          requests = {
            cpu    = "25m"
            memory = "64Mi"
          }

          limits = {
            memory = "128Mi"
          }
        }

        podDisruptionBudget = {
          enabled      = var.replica_count > 1
          minAvailable = 1
        }
      }
    })
  ]

  depends_on = [
    aws_eks_pod_identity_association.external_secrets_association
  ]
}