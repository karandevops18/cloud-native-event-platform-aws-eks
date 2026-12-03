
terraform {
  backend "s3" {
    bucket       = "cloud-native-event-platform-tfstate-637131561898-us-east-2"
    key          = "cloud-native-event-platform/github-oidc/terraform.tfstate"
    region       = "us-east-2"
    encrypt      = true
    use_lockfile = true
  }
}
