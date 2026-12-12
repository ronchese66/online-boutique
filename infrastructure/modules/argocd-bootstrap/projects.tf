resource "kubernetes_manifest" "argocd_bootstrap_project" {
  manifest = {
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "AppProject"

    metadata = {
      name      = "bootstrap"
      namespace = "argocd"
    }

    spec = {
      sourceRepos = [var.repository_url]

      destinations = [
        {
          server    = "https://kubernetes.default.svc"
          namespace = "argocd"
        }
      ]

      clusterResourceWhitelist = []

      namespaceResourceWhitelist = [
        {
          group = "argoproj.io"
          kind  = "Application"
        }
      ]
    }
  }
}

resource "kubernetes_manifest" "argocd_application_project" {
  manifest = {
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "AppProject"

    metadata = {
      name      = "online-boutique"
      namespace = "argocd"
    }

    spec = {
      sourceRepos = [var.repository_url]

      destinations = [
        {
          server    = "https://kubernetes.default.svc"
          namespace = "online-boutique"
        }
      ]

      clusterResourceWhitelist = []

      namespaceResourceWhitelist = [
        { group = "", kind = "Service" },
        { group = "", kind = "ConfigMap" },
        { group = "", kind = "ServiceAccount" },
        { group = "", kind = "Secret" },
        { group = "", kind = "Pod" },
        { group = "apps", kind = "Deployment" },
        { group = "apps", kind = "ReplicaSet" },
        { group = "autoscaling", kind = "HorizontalPodAutoscaler" },
        { group = "policy", kind = "PodDisruptionBudget" },
        { group = "networking.k8s.io", kind = "Ingress" },
        { group = "external-secrets.io", kind = "SecretStore" },
        { group = "external-secrets.io", kind = "ExternalSecret" }
      ]
    }
  }
}

resource "kubernetes_manifest" "argocd_observability_project" {
  manifest = {
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "AppProject"

    metadata = {
      name      = "observability"
      namespace = "argocd"
    }

    spec = {
      sourceRepos = [var.repository_url]

      destinations = [
        for namespace in ["monitoring", "logging"] : {
          server    = "https://kubernetes.default.svc"
          namespace = namespace
        }
      ]

      clusterResourceWhitelist = []
    }
  }
}

resource "kubernetes_manifest" "argocd_default_project" {
  manifest = {
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "AppProject"

    metadata = {
      name      = "default"
      namespace = "argocd"
    }

    spec = {
      sourceRepos              = []
      destinations             = []
      clusterResourceWhitelist = []

      namespaceResourceBlacklist = [
        {
          group = "*"
          kind  = "*"
        }
      ]
    }
  }

  field_manager {
    force_conflicts = true
  }

  lifecycle {
    prevent_destroy = true
  }
}