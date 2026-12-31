# Infrastructure reference

- `ec2-user-data.sh`: Amazon Linux 2023 bootstrap extracted from the capstone SOP. Review before deploying, including package availability, TLS settings and configured Parameter Store paths.
- `parameter-store-policy.json`: replace YOUR_ACCOUNT_ID on your own account. Attach the documented AmazonSSMManagedInstanceCore and CloudWatchAgentServerPolicy separately.
- Architecture is provisioned through the AWS Console as documented in the [SOP](../docs/capstone-sop.md); no CloudFormation or Terraform template was included in the source.

The lab uses the database admin user; production should use a dedicated least-privilege user. No credentials are included.
