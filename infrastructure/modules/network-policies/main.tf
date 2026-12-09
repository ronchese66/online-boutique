resource "kubernetes_namespace_v1" "application_namespace" {
  metadata {
    name = "online-boutique"

    labels = {
      "pod-security.kubernetes.io/enforce"         = "restricted"
      "pod-security.kubernetes.io/enforce-version" = "v1.36"
      "pod-security.kubernetes.io/audit"           = "restricted"
      "pod-security.kubernetes.io/audit-version"   = "v1.36"
      "pod-security.kubernetes.io/warn"            = "restricted"
      "pod-security.kubernetes.io/warn-version"    = "v1.36"
    }
  }
}

resource "kubernetes_network_policy_v1" "default_deny_policy" {
  metadata {
    name      = "default-deny"
    namespace = kubernetes_namespace_v1.application_namespace.metadata[0].name
  }

  spec {
    pod_selector {}

    policy_types = ["Ingress", "Egress"]
  }
}

resource "kubernetes_network_policy_v1" "dns_access_policy" {
  metadata {
    name      = "allow-dns"
    namespace = kubernetes_namespace_v1.application_namespace.metadata[0].name
  }

  spec {
    pod_selector {}

    policy_types = ["Egress"]

    egress {
      to {
        namespace_selector {
          match_labels = {
            "kubernetes.io/metadata.name" = "kube-system"
          }
        }

        pod_selector {
          match_labels = {
            "k8s-app" = "kube-dns"
          }
        }
      }

      ports {
        port     = "53"
        protocol = "UDP"
      }

      ports {
        port     = "53"
        protocol = "TCP"
      }
    }
  }
}

resource "kubernetes_network_policy_v1" "microservice_traffic_policies" {
  for_each = local.service_policies

  metadata {
    name      = each.key
    namespace = kubernetes_namespace_v1.application_namespace.metadata[0].name
  }

  spec {
    pod_selector {
      match_labels = {
        app = each.key
      }
    }

    policy_types = ["Ingress", "Egress"]

    dynamic "ingress" {
      for_each = length(each.value.ingress) > 0 ? [each.value.ingress] : []

      content {
        from {
          pod_selector {
            match_expressions {
              key      = "app"
              operator = "In"
              values   = ingress.value
            }
          }
        }

        ports {
          port     = tostring(local.service_ports[each.key])
          protocol = "TCP"
        }
      }
    }

    dynamic "egress" {
      for_each = toset(each.value.egress)

      content {
        to {
          pod_selector {
            match_labels = {
              app = egress.value
            }
          }
        }

        ports {
          port     = tostring(local.service_ports[egress.value])
          protocol = "TCP"
        }
      }
    }
  }
}

resource "kubernetes_network_policy_v1" "alb_ingress_policy" {
  metadata {
    name      = "allow-alb"
    namespace = kubernetes_namespace_v1.application_namespace.metadata[0].name
  }

  spec {
    pod_selector {
      match_labels = {
        app = "frontend"
      }
    }

    policy_types = ["Ingress"]

    dynamic "ingress" {
      for_each = var.public_subnet_cidrs

      content {
        from {
          ip_block {
            cidr = ingress.value
          }
        }

        ports {
          port     = tostring(local.service_ports["frontend"])
          protocol = "TCP"
        }
      }
    }
  }
}

resource "kubernetes_network_policy_v1" "elasticache_egress_policy" {
  metadata {
    name      = "allow-elasticache"
    namespace = kubernetes_namespace_v1.application_namespace.metadata[0].name
  }

  spec {
    pod_selector {
      match_labels = {
        app = "cartservice"
      }
    }

    policy_types = ["Egress"]

    dynamic "egress" {
      for_each = var.private_subnet_cidrs

      content {
        to {
          ip_block {
            cidr = egress.value
          }
        }

        ports {
          port     = "6379"
          protocol = "TCP"
        }
      }
    }
  }
}