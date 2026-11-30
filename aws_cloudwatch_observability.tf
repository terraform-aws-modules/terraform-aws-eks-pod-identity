################################################################################
# AWS CloudWatch Observability
################################################################################

# https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/install-CloudWatch-Observability-EKS-addon.html
# `CloudWatchAgentServerPolicy` includes the X-Ray permissions the agent needs

resource "aws_iam_role_policy_attachment" "aws_cloudwatch_observability" {
  for_each = { for k, v in {
    CloudWatchAgentServerPolicy = "arn:${local.partition}:iam::aws:policy/CloudWatchAgentServerPolicy"
  } : k => v if var.create && var.attach_aws_cloudwatch_observability_policy }

  role       = aws_iam_role.this[0].name
  policy_arn = each.value
}
