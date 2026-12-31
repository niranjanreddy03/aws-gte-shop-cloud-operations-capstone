# GTE-Shop | AWS Cloud Operations Capstone

**Build • Break • Fix • Hand Over** — a two-tier AWS cloud operations lab demonstrating application deployment, network security, observability, fault diagnosis, and recovery.

**Author:** Indukuri Niranjan Reddy  
**Region:** ap-south-1 (Mumbai) · **Type:** Graduate Trainee Engineer capstone, December 2026

![GTE-Shop product listing](screenshots/d15-s03-working-shop.png)

## Project overview

GTE-Shop is a small Apache/PHP product catalogue backed by Amazon RDS MySQL. An internet-facing Application Load Balancer distributes HTTP traffic across EC2 instances in an Auto Scaling group spanning two Availability Zones. The database resides in private subnets. The lab demonstrates restricted security-group ingress, IAM roles, Session Manager, Parameter Store, CloudWatch and SNS, followed by three controlled fault-recovery exercises.

This repository is a portfolio adaptation of the original Day 15 SOP. It contains the proposed architecture, reference implementation, operating procedures, and redacted original console evidence; it is **not a one-click infrastructure deployment** or a live production service.

## Architecture

![Proposed AWS architecture](architecture/gte-shop-architecture.png)

The diagram is the proposed design from the SOP, not a manager-approved as-built diagram.

| Layer | AWS components | Role |
|---|---|---|
| Network | VPC, Internet Gateway, 2 public + 2 private subnets | Two-AZ network and separate private database tier |
| Traffic | Application Load Balancer, target group | HTTP:80 and health checks at `/health.html` |
| Compute | EC2, Amazon Linux 2023, launch template, Auto Scaling | Apache/PHP on t3.micro; min/desired 2, max 4 |
| Database | Amazon RDS MySQL | Private Single-AZ instance, product data, port 3306 |
| Security | Security groups, IAM, Session Manager, Parameter Store | Restricted ingress and scoped configuration access |
| Storage | Amazon S3 | Private assets/ and logs/ prefixes (not evidence of configured log delivery) |
| Observability | CloudWatch, SNS, AWS Budgets | Metrics, alarms, email subscription, cost guardrails |

## Security design

- ALB accepts public HTTP; the application accepts TCP 80 only from the ALB security group and has no inbound SSH rule.
- The RDS security group is designed to permit MySQL TCP 3306 only from the application security group; RDS is not publicly accessible.
- EC2 uses an IAM instance profile with SSM access, CloudWatch permissions, and a scoped Parameter Store read policy.
- The reference bootstrap retrieves DB configuration from Parameter Store without embedding a password in the source. Password is stored as SecureString; the app configuration file is outside the document root and restricts permissions.
- The reference implementation uses the AWS RDS CA bundle for TLS with certificate verification. IMDSv2 is required by the documented launch-template design.
- S3 block public access, versioning, and encryption are prescribed in the SOP.

The web tier intentionally uses public subnets, public IPv4 and HTTP for this cost-conscious lab; production requires HTTPS and private compute subnets.

## Implementation evidence

| Evidence | Result shown |
|---|---|
| [VPC resource map](screenshots/d15-s01a-vpc-resource-map.png) | Four subnets across two Availability Zones |
| [Auto Scaling configuration](screenshots/d15-s02d-auto-scaling-capacity.png) | Desired 2, scaling limits 2–4 |
| [Healthy registered targets](screenshots/d15-s02-healthy-targets.png) | Two healthy EC2 targets |
| [MySQL query](screenshots/d15-s03a-mysql-products.png) | Five rows in the products table |
| [Working application](screenshots/d15-s03-working-shop.png) | Five RDS-backed product records |
| [Private RDS](screenshots/d15-s04f-private-rds.png) | Publicly accessible: No |
| [Parameter Store](screenshots/d15-s04g-parameter-store.png) | Shop parameters and SecureString type |
| [Confirmed SNS subscription](screenshots/d15-s05a-sns-subscription.png) | Email subscription confirmed |
| [CloudWatch alarms](screenshots/d15-s05b-cloudwatch-alarms.png) | Seven alarms at capture, with mixed states |
| [CloudWatch dashboard](screenshots/d15-s05-cloudwatch-dashboard.png) | Request counts and target-health metrics |

## Fault injection and recovery

Controlled incident drills were documented in the original lab. These screenshots demonstrate symptoms and subsequent recovery, without asserting recovery durations or uninterrupted availability that were not recorded.

| Incident | Diagnosis and recovery | Evidence |
|---|---|---|
| 1 — Application unavailable | Missing application SG ingress, unhealthy targets; restore HTTP 80 from ALB SG | [504](screenshots/d15-s06a-incident-1-http-timeout.png) · [unhealthy targets](screenshots/d15-s06b-incident-1-unhealthy-targets.png) · [missing rule](screenshots/d15-s06c-incident-1-missing-ingress.png) · [recovered](screenshots/d15-s06d-incident-1-recovered-shop.png) |
| 2 — EC2 instance failure | ASG activity shows automatic replacement after termination; two targets healthy again | [termination](screenshots/d15-s06e-incident-2-instance-termination.png) · [replacement](screenshots/d15-s06f-incident-2-asg-replacement.png) · [healthy targets](screenshots/d15-s06g-incident-2-healthy-targets.png) |
| 3 — Database connectivity loss | Gateway timeout, Apache errors, TCP test times out; restore intended MySQL ingress and retest | [504](screenshots/d15-s06h-incident-3-gateway-timeout.png) · [diagnosis](screenshots/d15-s06i-incident-3-database-timeout.png) · [recovered](screenshots/d15-s06j-incident-3-recovered-shop.png) |

![ASG automatic replacement activity](screenshots/d15-s06f-incident-2-asg-replacement.png)

## Monitoring

| Alarm | Threshold | Period |
|---|---:|---:|
| ALB-generated HTTP 5XX | Sum > 5 | 1 minute |
| Unhealthy targets | Maximum ≥ 1 | 1 minute |
| ASG average CPU utilization | Average > 70% | 5 minutes |
| RDS CPU utilization | Average > 80% | 5 minutes |
| RDS free storage | Minimum < 2 GiB | 5 minutes |

![CloudWatch dashboard](screenshots/d15-s05-cloudwatch-dashboard.png)

The ALB-generated 5XX metric is distinct from target-generated 5XX responses. Static health checks can remain healthy during a database outage. The alarm screenshot includes insufficient-data and scaling-policy alarm states; it does not prove every alert was delivered.

## Deployment and operations

1. Review the [capstone SOP](docs/capstone-sop.md) and [architecture](architecture/gte-shop-architecture.png).
2. Provision a two-AZ VPC, security groups and EC2 IAM role; adapt the [scoped IAM policy](infra/parameter-store-policy.json) for your own account.
3. Create private RDS MySQL and four parameters under `/gte/shop/`: `db-host`, `db-user`, `db-password` (SecureString), `db-name`.
4. Create an Amazon Linux 2023 launch template using [EC2 user data](infra/ec2-user-data.sh). Configure the ALB, target group and ASG. The [PHP app](app/index.php) is extracted separately for review.
5. Use authorized Session Manager to connect to MySQL over TLS and apply [sample database SQL](database/init.sql) once.
6. Confirm healthy targets and product records, then configure the monitoring resources.
7. Follow the [operations runbook](docs/operations-runbook.md) and [incident response notes](docs/incident-response.md) for controlled drills and cleanup.

**Prerequisites:** AWS account with approved lab permissions and budget, AWS Console, and a Session Manager-managed EC2 instance. Resource creation may incur charges. No credentials or AWS account IDs are supplied.

The app/user-data files are reference code extracted from the SOP; the screenshot shows the actual lab UI, which differs stylistically. The repository has not been independently deployed on AWS.

## Cost management

The training plan used USD 100 in credits and a total training target under USD 15. The Day 15 planning estimate was USD 1–2 if resources were removed on the same day. The [captured bill](screenshots/d15-s08a-billing-estimate.png) shows a **pending December estimated grand total of USD 0.49**, not a final invoice or an isolated cost for this capstone. Cleanup completion, credit balance and exact incident timings were not independently evidenced in the source.

## Repository structure

```text
.
├── app/                        # PHP product catalogue and health endpoint
├── architecture/               # Proposed architecture diagram
├── database/init.sql            # Database schema and five sample products
├── docs/                       # SOP, operations, incident response
├── infra/                      # EC2 bootstrap and scoped IAM policy
├── screenshots/                # 30 individual redacted evidence images + index
├── scripts/verify.sh            # Health checks and troubleshooting commands
└── README.md
```

[Complete indexed screenshot gallery (30 captures)](screenshots/README.md)

## Production improvements

- Use HTTPS with ACM-managed certificates, AWS WAF and HTTP-to-HTTPS redirection.
- Place application instances in private subnets using approved outbound connectivity or VPC endpoints.
- Use Multi-AZ RDS, automated backups, restore drills and a dedicated least-privilege database user.
- Add secret rotation, health-check and target-5XX alerting, log delivery, infrastructure as code and a CI/CD pipeline.
- Document recovery time and recovery point objectives; validate operational readiness and cleanup evidence.

**Skills demonstrated:** AWS cloud operations, VPC networking, IAM, Linux, Apache/PHP, MySQL, load balancing, Auto Scaling, secure configuration, monitoring, incident troubleshooting, cost management, and technical documentation.

All evidence is derived from the supplied capstone report; account identifiers, live endpoints and other sensitive details are redacted. No new screenshots, incident metrics or manager approvals have been invented.
