locals {
  service_ports = {
    frontend              = 8080
    cartservice           = 7070
    checkoutservice       = 5050
    productcatalogservice = 3550
    currencyservice       = 7000
    paymentservice        = 50051
    shippingservice       = 50051
    recommendationservice = 8080
    emailservice          = 8080
    adservice             = 9555
  }

  service_connections = merge(
    {
      frontend = [
        "productcatalogservice",
        "currencyservice",
        "cartservice",
        "recommendationservice",
        "shippingservice",
        "checkoutservice",
        "adservice"
      ]

      checkoutservice = [
        "productcatalogservice",
        "shippingservice",
        "paymentservice",
        "emailservice",
        "currencyservice",
        "cartservice"
      ]

      recommendationservice = [
        "productcatalogservice"
      ]
    },
    var.environment == "dev" ? {
      loadgenerator = ["frontend"]
    } : {}
  )

  service_policies = {
    for service in setunion(
      toset(keys(local.service_ports)),
      toset(keys(local.service_connections))
      ) : service => {
      ingress = [
        for source, destinations in local.service_connections :
        source if contains(destinations, service)
      ]

      egress = try(local.service_connections[service], [])
    }
  }
}