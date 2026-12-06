resource "helm_release" "alb_controller_release" {
  name       = "aws-load-balancer-controller"
  repository = "https://aws.github.io/eks-charts"
  chart      = "aws-load-balancer-controller"
  version    = local.chart_version
  namespace  = "kube-system"

  atomic  = true
  wait    = true
  timeout = 600

  values = [
    yamlencode({
      clusterName  = var.cluster_name
      region       = "us-east-1"
      vpcId        = var.vpc_id
      replicaCount = var.replica_count

      ingressClass      = "alb"
      defaultTargetType = "ip"
      hostNetwork       = false

      enableServiceMutatorWebhook = false

      serviceAccount = {
        create = true
        name   = "aws-load-balancer-controller"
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
          cpu    = "100m"
          memory = "128Mi"
        }

        limits = {
          memory = "512Mi"
        }
      }

      podDisruptionBudget = var.replica_count > 1 ? {
        maxUnavailable = 1
      } : {}

      defaultTags = {
        Project     = "online-boutique"
        Environment = var.environment
        Owner       = "ronchese"
        ManagedBy   = "AWSLoadBalancerController"
      }
    })
  ]

  depends_on = [
    aws_eks_pod_identity_association.alb_controller_association
  ]
}