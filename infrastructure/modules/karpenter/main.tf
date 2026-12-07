resource "helm_release" "karpenter_crd_release" {
  name       = "karpenter-crd"
  repository = "oci://public.ecr.aws/karpenter"
  chart      = "karpenter-crd"
  version    = local.chart_version
  namespace  = "kube-system"

  atomic  = true
  wait    = true
  timeout = 600
}

resource "helm_release" "karpenter_controller_release" {
  name       = "karpenter"
  repository = "oci://public.ecr.aws/karpenter"
  chart      = "karpenter"
  version    = local.chart_version
  namespace  = "kube-system"

  atomic    = true
  wait      = true
  timeout   = 600
  skip_crds = true

  values = [
    yamlencode({
      replicas = var.replica_count

      serviceAccount = {
        create = true
        name   = "karpenter"
      }

      settings = {
        clusterName       = var.cluster_name
        interruptionQueue = aws_sqs_queue.karpenter_interruption_queue.name
        eksControlPlane   = true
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

      controller = {
        resources = {
          requests = {
            cpu    = var.replica_count == 1 ? "250m" : "500m"
            memory = var.replica_count == 1 ? "256Mi" : "512Mi"
          }

          limits = {
            memory = var.replica_count == 1 ? "512Mi" : "1Gi"
          }
        }
      }
    })
  ]

  depends_on = [
    helm_release.karpenter_crd_release,
    aws_iam_role_policy_attachment.karpenter_controller_attachments,
    aws_eks_pod_identity_association.karpenter_controller_association,
    aws_eks_access_entry.karpenter_node_access,
    aws_cloudwatch_event_target.karpenter_interruption_targets
  ]
}