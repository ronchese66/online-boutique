locals {
  interruption_events = {
    health = {
      source      = ["aws.health"]
      detail-type = ["AWS Health Event"]
    }

    spot = {
      source      = ["aws.ec2"]
      detail-type = ["EC2 Spot Instance Interruption Warning"]
    }

    rebalance = {
      source      = ["aws.ec2"]
      detail-type = ["EC2 Instance Rebalance Recommendation"]
    }

    instance-state = {
      source      = ["aws.ec2"]
      detail-type = ["EC2 Instance State-change Notification"]
    }
  }
}

resource "aws_sqs_queue" "karpenter_interruption_queue" {
  name                      = "online-boutique-${var.environment}-karpenter"
  message_retention_seconds = 300
  sqs_managed_sse_enabled   = true
}

resource "aws_cloudwatch_event_rule" "karpenter_interruption_rules" {
  for_each = local.interruption_events

  name          = "online-boutique-${var.environment}-karpenter-${each.key}"
  event_pattern = jsonencode(each.value)
}

resource "aws_sqs_queue_policy" "karpenter_interruption_policy" {
  queue_url = aws_sqs_queue.karpenter_interruption_queue.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowEventBridge"
        Effect = "Allow"

        Principal = {
          Service = "events.amazonaws.com"
        }

        Action   = "sqs:SendMessage"
        Resource = aws_sqs_queue.karpenter_interruption_queue.arn

        Condition = {
          ArnEquals = {
            "aws:SourceArn" = [
              for rule in aws_cloudwatch_event_rule.karpenter_interruption_rules : rule.arn
            ]
          }
        }
      },
      {
        Sid       = "DenyInsecureTransport"
        Effect    = "Deny"
        Principal = "*"
        Action    = "sqs:*"
        Resource  = aws_sqs_queue.karpenter_interruption_queue.arn

        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      }
    ]
  })
}

resource "aws_cloudwatch_event_target" "karpenter_interruption_targets" {
  for_each = aws_cloudwatch_event_rule.karpenter_interruption_rules

  rule      = each.value.name
  target_id = "KarpenterInterruptionQueue"
  arn       = aws_sqs_queue.karpenter_interruption_queue.arn

  depends_on = [
    aws_sqs_queue_policy.karpenter_interruption_policy
  ]
}