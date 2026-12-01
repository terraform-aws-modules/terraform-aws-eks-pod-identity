
################################################################################
# VPC CNI Policy
################################################################################

data "aws_iam_policy_document" "vpc_cni" {
  count = var.create && var.attach_aws_vpc_cni_policy ? 1 : 0

  source_policy_documents   = [data.aws_iam_policy_document.base[0].json]
  override_policy_documents = var.override_policy_documents

  # https://github.com/aws/aws-network-policy-agent#enable-cloudwatch-logs
  # TODO - remove at next breaking change, when `aws_vpc_cni_cloudwatch_logs_cluster_names` defaults to `["*"]`
  dynamic "statement" {
    for_each = var.aws_vpc_cni_enable_cloudwatch_logs && var.aws_vpc_cni_cloudwatch_logs_cluster_names == null ? [1] : []

    content {
      sid = "CloudWatchLogs"
      actions = [
        "logs:DescribeLogGroups",
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents",
      ]
      resources = ["*"]
    }
  }

  dynamic "statement" {
    for_each = var.aws_vpc_cni_enable_cloudwatch_logs && var.aws_vpc_cni_cloudwatch_logs_cluster_names != null ? [1] : []

    content {
      sid = "CloudWatchLogsWrites"
      actions = [
        "logs:CreateLogGroup",
        "logs:CreateLogStream",
        "logs:PutLogEvents",
      ]
      # The agent logs to /aws/k8s-cluster/cluster on nodes without the `aws:eks:cluster-name` tag (Karpenter, self-managed)
      # https://github.com/aws/aws-network-policy-agent/blob/main/pkg/ebpf/events/events.go
      resources = concat(
        [for name in var.aws_vpc_cni_cloudwatch_logs_cluster_names : "arn:${local.partition}:logs:*:*:log-group:/aws/eks/${name}/cluster:*"],
        ["arn:${local.partition}:logs:*:*:log-group:/aws/k8s-cluster/cluster:*"],
      )
    }
  }

  dynamic "statement" {
    for_each = var.aws_vpc_cni_enable_cloudwatch_logs && var.aws_vpc_cni_cloudwatch_logs_cluster_names != null ? [1] : []

    content {
      sid       = "CloudWatchLogsReads"
      actions   = ["logs:DescribeLogGroups"]
      resources = ["arn:${local.partition}:logs:*:*:log-group::log-stream*"]
    }
  }

  # TODO - emit only when IPv4 or IPv6 is enabled at next breaking change
  statement {
    actions   = ["ec2:CreateTags"]
    resources = ["arn:${local.partition}:ec2:*:*:network-interface/*"]
  }

  # https://github.com/aws/amazon-vpc-cni-k8s/blob/master/docs/iam-policy.md#sample-scope-down-iam-policy-for-ipv4-mode
  dynamic "statement" {
    for_each = var.aws_vpc_cni_enable_ipv4 ? [1] : []

    content {
      actions = [
        "ec2:AssignPrivateIpAddresses",
        "ec2:AttachNetworkInterface",
        "ec2:CreateNetworkInterface",
        "ec2:DeleteNetworkInterface",
        "ec2:DescribeInstances",
        "ec2:DescribeTags",
        "ec2:DescribeNetworkInterfaces",
        "ec2:DescribeInstanceTypes",
        "ec2:DescribeSecurityGroups",
        "ec2:DescribeSubnets",
        "ec2:DetachNetworkInterface",
        "ec2:ModifyNetworkInterfaceAttribute",
        "ec2:UnassignPrivateIpAddresses",
      ]
      resources = ["*"]
    }
  }

  # https://docs.aws.amazon.com/eks/latest/userguide/cni-iam-role.html#cni-iam-role-create-ipv6-policy
  dynamic "statement" {
    for_each = var.aws_vpc_cni_enable_ipv6 ? [1] : []

    content {
      actions = [
        "ec2:AssignIpv6Addresses",
        "ec2:DescribeInstances",
        "ec2:DescribeTags",
        "ec2:DescribeNetworkInterfaces",
        "ec2:DescribeInstanceTypes",
        "ec2:DescribeSecurityGroups",
        "ec2:DescribeSubnets",
      ]
      resources = ["*"]
    }
  }

  # https://github.com/aws/amazon-vpc-cni-k8s/blob/master/docs/iam-policy.md#sagemaker-hyperpod-nodes
  dynamic "statement" {
    for_each = var.aws_vpc_cni_enable_hyperpod ? [1] : []

    content {
      actions   = ["sagemaker:AttachClusterNodeNetworkInterface"]
      resources = ["arn:${local.partition}:sagemaker:*:*:cluster/*"]
    }
  }

  dynamic "statement" {
    for_each = var.aws_vpc_cni_enable_hyperpod ? [1] : []

    content {
      actions   = ["sts:GetCallerIdentity"]
      resources = ["*"]
    }
  }
}

locals {
  aws_vpc_cni_policy_name = coalesce(var.aws_vpc_cni_policy_name, "${var.policy_name_prefix}VPC_CNI")
}

resource "aws_iam_policy" "vpc_cni" {
  count = var.create && var.attach_aws_vpc_cni_policy ? 1 : 0

  name        = var.use_name_prefix ? null : local.aws_vpc_cni_policy_name
  name_prefix = var.use_name_prefix ? "${local.aws_vpc_cni_policy_name}-" : null
  path        = var.path
  description = "Permissions for Amazon VPC CNI"
  policy      = data.aws_iam_policy_document.vpc_cni[0].json

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "vpc_cni" {
  count = var.create && var.attach_aws_vpc_cni_policy ? 1 : 0

  role       = aws_iam_role.this[0].name
  policy_arn = aws_iam_policy.vpc_cni[0].arn
}
