resource "kubernetes_manifest" "karpenter_application_nodepools" {
  for_each = var.nodepools

  manifest = {
    apiVersion = "karpenter.sh/v1"
    kind       = "NodePool"

    metadata = {
      name = each.key
    }

    spec = {
      template = {
        metadata = {
          labels = {
            workload      = "application"
            workload-tier = each.key
          }
        }

        spec = {
          nodeClassRef = {
            group = "karpenter.k8s.aws"
            kind  = "EC2NodeClass"
            name  = kubernetes_manifest.karpenter_application_nodeclass.manifest.metadata.name
          }

          taints = [
            {
              key    = "workload-tier"
              value  = each.key
              effect = "NoSchedule"
            }
          ]

          expireAfter            = "720h"
          terminationGracePeriod = "10m"

          requirements = [
            {
              key      = "kubernetes.io/arch"
              operator = "In"
              values   = ["amd64"]
            },
            {
              key      = "kubernetes.io/os"
              operator = "In"
              values   = ["linux"]
            },
            {
              key      = "karpenter.sh/capacity-type"
              operator = "In"
              values   = each.value.capacity_types
            },
            {
              key      = "karpenter.k8s.aws/instance-family"
              operator = "In"
              values = [
                "c7i",
                "c7a",
                "c7i-flex",
                "m7i",
                "m7a",
                "m7i-flex"
              ]
            },
            {
              key      = "karpenter.k8s.aws/instance-cpu"
              operator = "In"
              values   = ["2", "4"]
            }
          ]
        }
      }

      limits = {
        cpu    = each.value.cpu_limit
        memory = each.value.memory_limit
      }

      disruption = {
        consolidationPolicy = "WhenEmptyOrUnderutilized"
        consolidateAfter    = var.consolidate_after

        budgets = [
          {
            nodes = "1"
          }
        ]
      }
    }
  }
}