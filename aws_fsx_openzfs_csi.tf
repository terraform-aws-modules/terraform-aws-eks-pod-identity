################################################################################
# FSx for OpenZFS CSI Driver Policy
################################################################################

# https://github.com/kubernetes-sigs/aws-fsx-openzfs-csi-driver/blob/main/docs/install.md

data "aws_iam_policy_document" "fsx_openzfs_csi" {
  count = var.create && var.attach_aws_fsx_openzfs_csi_policy ? 1 : 0

  source_policy_documents   = [data.aws_iam_policy_document.base[0].json]
  override_policy_documents = var.override_policy_documents

  statement {
    actions = [
      "iam:CreateServiceLinkedRole",
      "iam:AttachRolePolicy",
      "iam:PutRolePolicy",
    ]
    resources = coalescelist(var.aws_fsx_openzfs_csi_service_role_arns, ["arn:${local.partition}:iam::*:role/aws-service-role/fsx.amazonaws.com/*"])
  }

  statement {
    actions   = ["iam:CreateServiceLinkedRole"]
    resources = ["*"]

    condition {
      test     = "StringLike"
      variable = "iam:AWSServiceName"
      values   = ["fsx.amazonaws.com"]
    }
  }

  statement {
    actions = [
      "fsx:CreateFileSystem",
      "fsx:UpdateFileSystem",
      "fsx:DeleteFileSystem",
      "fsx:DescribeFileSystems",
      "fsx:CreateVolume",
      "fsx:DeleteVolume",
      "fsx:DescribeVolumes",
      "fsx:CreateSnapshot",
      "fsx:DeleteSnapshot",
      "fsx:DescribeSnapshots",
      "fsx:TagResource",
      "fsx:ListTagsForResource",
    ]
    resources = ["*"]
  }
}

locals {
  aws_fsx_openzfs_csi_policy_name = coalesce(var.aws_fsx_openzfs_csi_policy_name, "${var.policy_name_prefix}FSxForOpenZFS_CSI")
}

resource "aws_iam_policy" "fsx_openzfs_csi" {
  count = var.create && var.attach_aws_fsx_openzfs_csi_policy ? 1 : 0

  name        = var.use_name_prefix ? null : local.aws_fsx_openzfs_csi_policy_name
  name_prefix = var.use_name_prefix ? "${local.aws_fsx_openzfs_csi_policy_name}-" : null
  path        = var.path
  description = "Permissions to manage FSx OpenZFS volumes via the container storage interface (CSI) driver"
  policy      = data.aws_iam_policy_document.fsx_openzfs_csi[0].json

  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "fsx_openzfs_csi" {
  count = var.create && var.attach_aws_fsx_openzfs_csi_policy ? 1 : 0

  role       = aws_iam_role.this[0].name
  policy_arn = aws_iam_policy.fsx_openzfs_csi[0].arn
}
