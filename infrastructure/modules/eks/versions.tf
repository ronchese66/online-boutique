locals {
  kubernetes_version = "1.36"

  addon_versions = {
    vpc-cni                = "v1.22.4-eksbuild.14"
    coredns                = "v1.14.7-eksbuild.35"
    kube-proxy             = "v1.36.0-eksbuild.65"
    eks-pod-identity-agent = "v1.4.1-eksbuild.3"
    aws-ebs-csi-driver     = "v1.69.0-eksbuild.1"
  }
}