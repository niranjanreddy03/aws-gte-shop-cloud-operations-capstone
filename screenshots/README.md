# Screenshot evidence

Original screenshots were extracted from the Day 15 SOP, renamed and redacted for public portfolio use. Values obscured by solid masks are not part of the evidence. Screenshots are point-in-time captures, not a live environment.

The proposed architecture diagram is in [architecture/](../architecture/gte-shop-architecture.png).

| Reference | Screenshot | Evidence |
|---|---|---|
| D15-S01a | [View](d15-s01a-vpc-resource-map.png) | VPC with four subnets across two Availability Zones. |
| D15-S02a | [View](d15-s02a-launch-template.png) | EC2 launch template and version details. |
| D15-S02b | [View](d15-s02b-target-group-created.png) | HTTP target group created before target registration. |
| D15-S02c | [View](d15-s02c-application-load-balancer.png) | Internet-facing ALB active; reachability warning was visible at capture. |
| D15-S02d | [View](d15-s02d-auto-scaling-capacity.png) | Auto Scaling desired capacity 2, minimum 2, maximum 4. |
| D15-S02e | [View](d15-s02e-ec2-instances.png) | Two running EC2 instances across different Availability Zones. |
| D15-S02 | [View](d15-s02-healthy-targets.png) | Both registered ALB targets are Healthy. |
| D15-S03a | [View](d15-s03a-mysql-products.png) | MySQL SELECT returns five products. |
| D15-S03 | [View](d15-s03-working-shop.png) | GTE-Shop renders five MySQL-backed products. |
| D15-S03b | [View](d15-s03b-s3-assets-and-logs.png) | S3 bucket containing assets/ and logs/ prefixes. |
| D15-S04a | [View](d15-s04a-alb-security-group.png) | ALB security group HTTP port 80 rule. |
| D15-S04b | [View](d15-s04b-application-security-group.png) | Application security group HTTP rule from ALB security group (resource IDs masked). |
| D15-S04c | [View](d15-s04c-database-security-group.png) | Database security group MySQL port 3306; source restriction documented in the SOP. |
| D15-S04d | [View](d15-s04d-ec2-iam-role.png) | EC2 IAM role with SSM, CloudWatch and customer inline policy. |
| D15-S04f | [View](d15-s04f-private-rds.png) | RDS connectivity settings show Publicly accessible: No. |
| D15-S04g | [View](d15-s04g-parameter-store.png) | Four shop parameters; password type SecureString. The image does not expose values. |
| D15-S05a | [View](d15-s05a-sns-subscription.png) | SNS email subscription confirmed. |
| D15-S05b | [View](d15-s05b-cloudwatch-alarms.png) | Seven alarms at capture, including five project alarms and two target-tracking alarms; mixed states. |
| D15-S05 | [View](d15-s05-cloudwatch-dashboard.png) | Dashboard displays request count, target 4XX, healthy and unhealthy host counts. |
| D15-S06a | [View](d15-s06a-incident-1-http-timeout.png) | Incident 1: 504 Gateway Time-out. |
| D15-S06b | [View](d15-s06b-incident-1-unhealthy-targets.png) | Incident 1: two unhealthy targets with request timeouts. |
| D15-S06c | [View](d15-s06c-incident-1-missing-ingress.png) | Incident 1: application security group has no inbound rules. |
| D15-S06d | [View](d15-s06d-incident-1-recovered-shop.png) | Incident 1: shop displays product records after recovery. |
| D15-S06e | [View](d15-s06e-incident-2-instance-termination.png) | Incident 2: one EC2 instance termination initiated. |
| D15-S06f | [View](d15-s06f-incident-2-asg-replacement.png) | Incident 2: ASG activity shows successful replacement. |
| D15-S06g | [View](d15-s06g-incident-2-healthy-targets.png) | Incident 2: two healthy targets restored. |
| D15-S06h | [View](d15-s06h-incident-3-gateway-timeout.png) | Incident 3: 504 Gateway Time-out. |
| D15-S06i | [View](d15-s06i-incident-3-database-timeout.png) | Incident 3: Apache timeout log and corrected database TCP test returns 124. |
| D15-S06j | [View](d15-s06j-incident-3-recovered-shop.png) | Incident 3: product listing visible after recovery. |
| D15-S08a | [View](d15-s08a-billing-estimate.png) | Pending December 2026 estimated grand total of USD 0.49; not an isolated Day 15 invoice. |

No dedicated screenshot for manager-approved design, DB subnet group, AWS Budget verification, incident notification email, or full cleanup was embedded in the supplied SOP. No new evidence has been fabricated.
