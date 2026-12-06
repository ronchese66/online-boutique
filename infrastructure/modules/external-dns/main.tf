resource "helm_release" "external_dns_release" {
  name       = "external-dns"
  repository = "https://kubernetes-sigs.github.io/external-dns/"
  chart      = "external-dns"
  version    = local.chart_version
  namespace  = "kube-system"

  atomic  = true
  wait    = true
  timeout = 600

  values = [
    yamlencode({
      replicaCount = 1

      provider = {
        name = "aws"
      }

      sources = [
        "ingress"
      ]

      policy     = "sync"
      registry   = "txt"
      txtOwnerId = var.cluster_name
      txtPrefix  = "%%{record_type}-external-dns."

      domainFilters = [
        var.domain_name
      ]

      extraArgs = concat([
        "--aws-zone-type=public",
        "--zone-id-filter=${var.zone_id}",
        "--ingress-class=alb"
        ], var.environment == "dev" ? [
        "--aws-zone-match-parent"
        ] : [
        "--exclude-domains=dev.ronchese.pp.ua"
      ])

      serviceAccount = {
        create = true
        name   = "external-dns"
      }

      rbac = {
        create = true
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
          cpu    = "50m"
          memory = "64Mi"
        }

        limits = {
          memory = "128Mi"
        }
      }
    })
  ]

  depends_on = [
    aws_eks_pod_identity_association.external_dns_association
  ]
}