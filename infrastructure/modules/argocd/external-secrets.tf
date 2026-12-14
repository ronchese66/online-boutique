resource "kubernetes_manifest" "argocd_secret_store" {
  manifest = {
    apiVersion = "external-secrets.io/v1"
    kind       = "SecretStore"

    metadata = {
      name      = "aws-secrets-manager"
      namespace = helm_release.argocd_release.namespace
    }

    spec = {
      provider = {
        aws = {
          service = "SecretsManager"
          region  = "us-east-1"
        }
      }
    }
  }
}

resource "kubernetes_manifest" "argocd_external_secret" {
  manifest = {
    apiVersion = "external-secrets.io/v1"
    kind       = "ExternalSecret"

    metadata = {
      name      = "argocd-credentials"
      namespace = helm_release.argocd_release.namespace

      annotations = {
        "credentials-version" = tostring(local.credentials_version)
      }
    }

    spec = {
      refreshPolicy = "OnChange"

      secretStoreRef = {
        name = kubernetes_manifest.argocd_secret_store.manifest.metadata.name
        kind = "SecretStore"
      }

      target = {
        name           = "argocd-secret"
        creationPolicy = "Merge"
        deletionPolicy = "Retain"

        template = {
          engineVersion = "v2"
          mergePolicy   = "Replace"

          data = {
            "admin.password"                  = "{{ .admin_password | bcrypt }}"
            "admin.passwordMtime"             = "{{ now | date \"2006-01-02T15:04:05Z07:00\" }}"
            "accounts.readonly.password"      = "{{ .readonly_password | bcrypt }}"
            "accounts.readonly.passwordMtime" = "{{ now | date \"2006-01-02T15:04:05Z07:00\" }}"
          }
        }
      }

      dataFrom = [
        {
          extract = {
            key = aws_secretsmanager_secret.argocd_credentials.name
          }
        }
      ]
    }
  }

  depends_on = [
    aws_secretsmanager_secret_version.argocd_credentials_version
  ]
}