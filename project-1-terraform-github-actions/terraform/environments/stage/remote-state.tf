
data "terraform_remote_state" "shared" {
  backend = "s3"

  config = {
    bucket = "cloud-native-event-platform-tfstate-637131561898-us-east-2"
    key    = "cloud-native-event-platform/shared/terraform.tfstate"
    region = var.aws_region
  }
}

data "terraform_remote_state" "github_oidc" {
  backend = "s3"

  config = {
    bucket = "cloud-native-event-platform-tfstate-637131561898-us-east-2"
    key    = "cloud-native-event-platform/github-oidc/terraform.tfstate"
    region = var.aws_region
  }
}
