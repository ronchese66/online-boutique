resource "helm_release" "argocd_release" {
  name             = "argocd"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = local.chart_version
  namespace        = "argocd"
  create_namespace = true

  atomic  = true
  wait    = true
  timeout = 600

  values = [
    yamlencode({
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

        networkPolicy = {
          create = true

          metricsNamespaceSelector = {
            matchLabels = {
              "kubernetes.io/metadata.name" = "monitoring"
            }
          }
        }

        topologySpreadConstraints = var.replica_count > 1 ? [
          {
            maxSkew           = 1
            topologyKey       = "topology.kubernetes.io/zone"
            whenUnsatisfiable = "DoNotSchedule"
          }
        ] : []
      }

      configs = {
        cm = {
          "admin.enabled"           = "true"
          "users.anonymous.enabled" = "false"
          "accounts.readonly"        = "login"
        }

        rbac = {
          "policy.default"   = ""
          "policy.csv"       = "g, readonly, role:readonly"
          "policy.matchMode" = "glob"
        }
      }

      dex = {
        enabled = false
      }

      notifications = {
        enabled = false
      }

      applicationSet = {
        replicas = 0
      }

      controller = {
        replicas = 1

        metrics = {
          enabled = true
        }

        resources = {
          requests = {
            cpu    = "200m"
            memory = "384Mi"
          }

          limits = {
            memory = "768Mi"
          }
        }
      }

      repoServer = {
        replicas = var.replica_count

        metrics = {
          enabled = true
        }

        resources = {
          requests = {
            cpu    = "150m"
            memory = "256Mi"
          }

          limits = {
            memory = "512Mi"
          }
        }

        pdb = {
          enabled      = var.replica_count > 1
          minAvailable = 1
        }
      }

      server = {
        replicas = var.replica_count

        metrics = {
          enabled = true
        }

        service = {
          type = "ClusterIP"
        }

        resources = {
          requests = {
            cpu    = "100m"
            memory = "128Mi"
          }

          limits = {
            memory = "256Mi"
          }
        }

        pdb = {
          enabled      = var.replica_count > 1
          minAvailable = 1
        }
      }

      redis = {
        enabled = true

        metrics = {
          enabled = true
        }

        exporter = {
          enabled = true

          resources = {
            requests = {
              cpu    = "10m"
              memory = "32Mi"
            }

            limits = {
              memory = "64Mi"
            }
          }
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
      }

      redisSecretInit = {
        resources = {
          requests = {
            cpu    = "50m"
            memory = "64Mi"
          }

          limits = {
            memory = "128Mi"
          }
        }
      }
    })
  ]
}

resource "kubernetes_labels" "argocd_pss_labels" {
  api_version = "v1"
  kind        = "Namespace"

  metadata {
    name = helm_release.argocd_release.namespace
  }

  labels = {
    "pod-security.kubernetes.io/enforce"         = "restricted"
    "pod-security.kubernetes.io/enforce-version" = "v1.36"
    "pod-security.kubernetes.io/audit"           = "restricted"
    "pod-security.kubernetes.io/audit-version"   = "v1.36"
    "pod-security.kubernetes.io/warn"            = "restricted"
    "pod-security.kubernetes.io/warn-version"    = "v1.36"
  }

  depends_on = [helm_release.argocd_release]
}