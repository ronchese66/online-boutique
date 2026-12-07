resource "kubernetes_manifest" "karpenter_application_nodeclass" {
  manifest = {
    apiVersion = "karpenter.k8s.aws/v1"
    kind       = "EC2NodeClass"

    metadata = {
      name = "application"
    }

    spec = {
      amiSelectorTerms = [
        {
          alias = "al2023@${local.ami_version}"
        }
      ]

      instanceProfile = var.instance_profile_name

      subnetSelectorTerms = [
        {
          tags = {
            "karpenter.sh/discovery" = var.cluster_name
          }
        }
      ]

      securityGroupSelectorTerms = [
        {
          tags = {
            "karpenter.sh/discovery" = var.cluster_name
          }
        }
      ]

      associatePublicIPAddress = false

      metadataOptions = {
        httpEndpoint            = "enabled"
        httpProtocolIPv6        = "disabled"
        httpPutResponseHopLimit = 1
        httpTokens              = "required"
      }

      blockDeviceMappings = [
        {
          deviceName = "/dev/xvda"

          ebs = {
            volumeSize          = "${var.root_volume_size}Gi"
            volumeType          = "gp3"
            encrypted           = true
            deleteOnTermination = true
          }
        }
      ]

      tags = {
        Project     = "online-boutique"
        Environment = var.environment
        Owner       = "ronchese"
        ManagedBy   = "Karpenter"
      }
    }
  }
}