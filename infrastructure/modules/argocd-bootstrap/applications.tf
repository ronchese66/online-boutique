resource "kubernetes_manifest" "argocd_root_application" {
  manifest = {
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "Application"

    metadata = {
      name      = "root"
      namespace = "argocd"

      finalizers = [
        "resources-finalizer.argocd.argoproj.io"
      ]
    }

    spec = {
      project = kubernetes_manifest.argocd_bootstrap_project.manifest.metadata.name

      source = {
        repoURL        = var.repository_url
        targetRevision = "main"
        path           = "gitops/environments/${var.environment}/applications"
      }

      destination = {
        server    = "https://kubernetes.default.svc"
        namespace = "argocd"
      }

      syncPolicy = {
        automated = {
          enabled    = var.environment == "dev"
          prune      = var.environment == "dev"
          selfHeal   = var.environment == "dev"
          allowEmpty = var.environment == "dev"
        }
      }
    }
  }

  depends_on = [
    kubernetes_manifest.argocd_application_project,
    kubernetes_manifest.argocd_observability_project,
    kubernetes_manifest.argocd_default_project
  ]
}