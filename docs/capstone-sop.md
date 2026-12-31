# Day 15 Capstone – Standard Operating Procedure

Public portfolio adaptation of the supplied GTE-Shop SOP. The original report remains private. Source screenshot evidence is indexed separately; draft/expected results are not represented as completed tests.


## 2. Purpose

This SOP describes the independent implementation of GTE-Shop, a secure, monitored, highly available two-tier application on AWS. It demonstrates deployment, validation, incident diagnosis and recovery, operational handover and cost-controlled cleanup.

## 3. Scope

Covers VPC, IAM, EC2 launch template, SSM Parameter Store, Application Load Balancer (ALB), Auto Scaling, private Amazon RDS MySQL, S3, CloudWatch, SNS, AWS Budgets and optional CloudFormation; three manager-triggered incident drills; a runbook, knowledge check, and final cleanup. The lab uses HTTP and a Single-AZ RDS instance; HTTPS, WAF, full production disaster recovery, and CI/CD are future improvements.

## 4. Prerequisites

AWS console access through the MFA-enabled IAM administrator; permission to create and delete the required lab resources. Use Mumbai (ap-south-1).

Manager-approved architecture and build plan; the training budget is USD 100 credits with a total training target below USD 15.

Existing Day 03 VPC with two public and two private subnets across two Availability Zones, or an approved new VPC (Day 14 CloudFormation optional). No NAT Gateway.

Browser, diagrams.net, screenshot tool, email access for SNS, and AWS CLI in Windows CMD if needed. Use the EC2 Session Manager Linux shell for Bash and MySQL commands.

SSM-managed EC2 instance role with Parameter Store and CloudWatch access; approved RDS credentials; account service quotas and credit availability verified.

Use the tags Owner=Niranjan, Project=GTE-Training, Day=Day15, Environment=Lab wherever supported. Mask credentials, full account ID, email and sensitive URLs.

## 5. Architecture diagram

Internet traffic enters an internet-facing ALB across two public subnets. The ALB forwards HTTP to two EC2 application instances in an Auto Scaling group. The application retrieves records from private RDS MySQL over port 3306. SSM supplies secure configuration, CloudWatch monitors the stack, SNS delivers alarms, and S3 is reserved for assets/logs. The app instances use public subnets with restricted inbound rules and public IPv4 for outbound repository and SSM connectivity; production should use private application subnets with approved outbound access.

![Proposed architecture](../architecture/gte-shop-architecture.png)
Figure 1. Proposed GTE-Shop architecture (design draft; replace with manager-approved diagrams.net export for D15-S01).

### Resource plan

| Resource | Name / configuration | Purpose |
| --- | --- | --- |
| VPC / AZs | gte-vpc-day03 or gte-vpc-day15; ap-south-1a and 1b | Two public + two private subnets |
| Security groups | gte-sg-alb-day15; gte-sg-app-day15; gte-sg-db-day15 | HTTP and MySQL trust chain |
| EC2 role and launch template | gte-role-ec2-day15; gte-lt-web; t3.micro, AL2023 x86, 8 GiB gp3 | SSM, PHP, Apache, IMDSv2 |
| Load balancing and ASG | gte-alb-shop-day15; gte-tg-shop-day15; gte-asg-shop-day15 | HTTP :80; min 2, desired 2, max 4 |
| RDS | gte-rds-shop; gte-db-subnet-day15; db.t3.micro or db.t4g.micro, 20 GiB | Private MySQL; gteshop/products |
| S3 / Parameter Store | gte-shop-<unique-suffix>-day15 (unique); /gte/shop/* | Private assets/logs; 4 DB config values |
| Monitoring | gte-alerts; gte-shop-dashboard; gte-shop-* alarms | Email and health/CPU/storage metrics |
| Cost plan | USD 1–2 estimated if same day cleanup | Delete billable resources in order |

## 6. Procedure

Perform the phases in order. Results below are expected outcomes; actual evidence and completion must be recorded in Sections 6–10. Confirm manager approval before building and before incident drills or destructive cleanup.

| Step | Action (what to click / command to run) | Expected result | Screenshot ref |
| --- | --- | --- | --- |
| 1 | A – Design (09:30–10:30). Create GTE-Shop diagram in diagrams.net with VPC, both AZs, subnets, SGs, data flow, monitoring and budget. Obtain manager approval; review the resource plan, tags, size and cleanup order. | Approved design and estimated cost. | D15-S01 |
| 2 | B – Build (10:30–13:30). AWS Console → VPC → Your VPCs. Reuse gte-vpc-day03 or create gte-vpc-day15 with CIDR 10.10.0.0/16, two AZs, 2 public and 2 private subnets, DNS enabled, no NAT. Example CIDRs: public 10.10.1.0/24 and 10.10.2.0/24; private 10.10.3.0/24 and 10.10.4.0/24. Verify public route 0.0.0.0/0 → IGW. | VPC resource map with public/private routes and subnets. | D15-S01a |
| 3 | EC2 → Security Groups → Create gte-sg-alb-day15 in the VPC. Inbound HTTP 80 from 0.0.0.0/0. Keep appropriate outbound access. | ALB accepts public HTTP. | D15-S04a |
| 4 | Create gte-sg-app-day15. Inbound HTTP 80 only from gte-sg-alb-day15; no SSH 22. Allow outbound HTTPS and DB access as needed. | App reachable only through ALB. | D15-S04b |
| 5 | Create gte-sg-db-day15. Inbound MySQL/Aurora 3306 only from gte-sg-app-day15; no public ingress. | DB access restricted to application SG. | D15-S04c |
| 6 | IAM → Roles → Create role → AWS service → EC2. Name gte-role-ec2-day15. Attach AmazonSSMManagedInstanceCore and CloudWatchAgentServerPolicy. Add the scoped inline policy from Appendix A; use default SSM key or approved KMS permissions if using a customer-managed key. | EC2 can use SSM, read four scoped parameters and publish authorized monitoring data. | D15-S04d |
| 7 | RDS → Subnet groups → Create gte-db-subnet-day15. Select the VPC and both private subnets, one per AZ. | Private DB subnet group available. | D15-S04e |
| 8 | RDS → Databases → Create database → Standard create → MySQL. Choose eligible small Single-AZ instance, db.t3.micro or db.t4g.micro, 20 GiB gp storage. ID gte-rds-shop; master user admin; self-managed strong password. Initial DB gteshop. Public access No; choose private subnet group and DB SG only; port 3306. Review cost; disable optional lab add-ons and deletion protection. Wait Available. | RDS available; private endpoint and SG. | D15-S04f |
| 9 | Systems Manager → Parameter Store → Create Standard parameters /gte/shop/db-host (RDS DNS), /gte/shop/db-user (admin), /gte/shop/db-password (SecureString), /gte/shop/db-name (gteshop). Do not display decrypted password. | Four parameters created; password encrypted. | D15-S04g |
| 10 | EC2 → Launch Templates → gte-lt-web → Actions → Modify template/Create new version, or create template. AL2023 x86, t3.micro, gp3 8 GiB, no key pair, no fixed subnet; App SG, gte-role-ec2-day15 instance profile, metadata token required (IMDSv2). Ensure lab instances receive public IPv4 in selected public subnets; paste Appendix B user data. | New launch template version; user data configures Apache and PHP. | D15-S02a |
| 11 | EC2 → Target Groups → Create gte-tg-shop-day15. Instances, HTTP 80, training VPC, HTTP1; health check HTTP /health.html, 200; interval 30s, timeout 5s, healthy/unhealthy thresholds 2. Skip manual registration. | Target group ready for ASG registration. | D15-S02b |
| 12 | EC2 → Load Balancers → Create application load balancer gte-alb-shop-day15. Internet-facing IPv4; two public subnets in distinct AZs; ALB SG; HTTP:80 listener forwards to target group. Wait Active. | ALB active with forwarding listener. | D15-S02c |
| 13 | EC2 → Auto Scaling Groups → Create gte-asg-shop-day15. Select Day 15 template version and two public subnets. Use template instance type (not attribute-based selection). Attach existing target group; enable ELB health checks, grace 300s. Desired 2, min 2, max 4; target tracking average CPU 70%, warmup 300s. Propagate tags. | ASG launches 2 instances across AZs. | D15-S02d/e |
| 14 | Connect to a running EC2 via EC2 → Instances → Connect → Session Manager. Run Appendix C commands to connect to RDS securely. Create products table and insert sample products; run SELECT. | Database and product data verified. | D15-S03a |
| 15 | EC2 → Target Groups → gte-tg-shop-day15 → Targets. Wait until both instances are Healthy. If unhealthy, inspect cloud-init output, httpd, local /health.html, network and SG. | Two healthy registered targets. | D15-S02 |
| 16 | EC2 → Load Balancers → copy ALB DNS. Browse http://<ALB-DNS>. Confirm GTE-Shop shows product records and hostname. Refresh several times (hostname variation is not guaranteed). | App displays RDS records through ALB. | D15-S03 |
| 17 | S3 → Create private general purpose bucket gte-shop-<unique-suffix>-day15 (append unique suffix if needed). Mumbai; block public access ON; SSE-S3; versioning ON. Create assets/ and logs/ prefixes, upload a sample asset. Provisioning the bucket alone does not enable log delivery. | Private bucket and folders. | D15-S03b |
| 18 | SNS → Topics → reuse/create Standard gte-alerts. Create Email subscription; confirm via inbox; verify Confirmed. | Confirmed alert recipient. | D15-S05a |
| 19 | CloudWatch → Alarms → All alarms → Create alarm for each metric in monitoring table below; choose correct ALB/target group/ASG/RDS dimensions. Notify gte-alerts. | Required 4 alarms and storage alarm configured. | D15-S05b |
| 20 | CloudWatch → Dashboards → Create gte-shop-dashboard. Add request count, ELB 5XX, healthy/unhealthy targets, ASG average CPU, RDS CPU and FreeStorageSpace widgets. Save. | Dashboard with key health metrics. | D15-S05 |
| 21 | Billing → Budgets. Verify Day 1 zero-spend and USD 10 monthly budget and alerts. Review SG chain, RDS publicly accessible No, IMDSv2 required, no SSH, tags. | Budget active; security controls confirmed. | D15-S05c / S04 |
| 22 | C – Incident 1 (manager triggers). Remove app SG HTTP 80 rule only with authorization. Observe failed requests/target health, inspect SG and restore HTTP 80 from ALB SG. Wait Healthy and retest. Record RCA and timestamps. | Website and targets recover. | D15-S06a–d |
| 23 | Incident 2 (manager triggers). Terminate one lab EC2 instance only. Inspect ASG Activity and remaining instance; demonstrate automatic replacement, Healthy targets and site availability. Capture alarm email if received. | ASG self-heals and restores 2 instances. | D15-S06e–g/k |
| 24 | Incident 3 (manager triggers). Remove/modify DB SG 3306 rule. Refresh website, review Apache errors and DB port test from Session Manager. Restore 3306 from App SG; refresh and verify products. | Database connectivity and app restored. | D15-S06h–j |
| 25 | D – Handover (15:30–17:00). Complete validation, RCA and operations runbook; present architecture, security, costs, incidents, improvements and lessons to manager in 10 minutes. | Handover ready; manager review pending. | D15-S02–06 |
| 26 | E – Full cleanup (17:00–18:00). After evidence and approval, delete ASG, ALB, target group, RDS without a final snapshot (lab only), unused snapshots, S3, alarms/dashboard, security groups, VPC and other training resources in Section 8. | Unneeded resources deleted; retained items recorded. | D15-S07 |
| 27 | Resource Groups & Tag Editor → Tag Editor → all regions → all supported types → Project=GTE-Training → Search resources. Check EC2 Global View and service consoles for untagged resources. | No unintended resources remain; document authorized retained items. | D15-S07 |
| 28 | Billing & Cost Management → Bills and Credits. Review cost for all 15 days, service-wise charges and credit balance; record actual values and date/time. | Reported charges and credits captured. | D15-S08 |

### CloudWatch alarm configuration

| Alarm name | Metric / dimension | Condition and statistic | Period |
| --- | --- | --- | --- |
| gte-shop-alb-5xx | AWS/ApplicationELB: HTTPCode_ELB_5XX_Count; LoadBalancer | Sum > 5 | 1 minute |
| gte-shop-unhealthy-targets | AWS/ApplicationELB: UnHealthyHostCount; TargetGroup + LoadBalancer | Maximum >= 1 | 1 minute |
| gte-shop-asg-cpu | AWS/EC2: CPUUtilization; AutoScalingGroupName | Average > 70% | 5 minutes |
| gte-shop-rds-cpu | AWS/RDS: CPUUtilization; DBInstanceIdentifier | Average > 80% | 5 minutes |
| gte-shop-rds-storage | AWS/RDS: FreeStorageSpace; DBInstanceIdentifier | Minimum < 2 GiB (2147483648 bytes; proposed lab threshold) | 5 minutes |

All alarms: 1 out of 1 datapoints to alarm for the lab; set notification to gte-alerts. Use missing-data behavior appropriate for the metric (e.g., not breaching for sparse ALB 5XX); verify actual state transitions. The ALB-generated 5XX count excludes application-generated 503s; optionally add HTTPCode_Target_5XX_Count for the DB incident. A static health check can remain healthy during DB failure.

### Screenshots

Insert screenshots in the numbered slots below. Capture full console context and region; use the same file reference and a one-line caption; highlight the relevant field and mask sensitive values. The eight main references match the trainee pack; lettered references provide additional evidence.

- D15-S01a – VPC resource map with public/private subnets in two Availability Zones. ([screenshot](../screenshots/d15-s01a-vpc-resource-map.png))
- D15-S02a – Launch template version details showing the AMI and security group. ([screenshot](../screenshots/d15-s02a-launch-template.png))
- D15-S02b – Target group created with HTTP port 80 and no registered targets at capture. ([screenshot](../screenshots/d15-s02b-target-group-created.png))
- D15-S02c – Internet-facing ALB active; the console notes that reachability may be impacted. ([screenshot](../screenshots/d15-s02c-application-load-balancer.png))
- D15-S02d – ASG configuration: minimum 2, desired 2 and maximum 4. ([screenshot](../screenshots/d15-s02d-auto-scaling-capacity.png))
- D15-S02e – EC2 Instances showing two running application instances in different AZs. ([screenshot](../screenshots/d15-s02e-ec2-instances.png))
- D15-S02 – Target group: both registered EC2 targets Healthy; ALB active. ([screenshot](../screenshots/d15-s02-healthy-targets.png))
- D15-S03a – Session Manager SQL SELECT showing the products table and rows. ([screenshot](../screenshots/d15-s03a-mysql-products.png))
- D15-S03 – GTE-Shop page displaying product records retrieved from AWS RDS MySQL. ([screenshot](../screenshots/d15-s03-working-shop.png))
- D15-S03b – S3 bucket with assets/ and logs/ prefixes. ([screenshot](../screenshots/d15-s03b-s3-assets-and-logs.png))
- D15-S04a – ALB security group: inbound HTTP port 80 rule. ([screenshot](../screenshots/d15-s04a-alb-security-group.png))
- D15-S04b – Application SG: HTTP 80 only from ALB SG; no SSH. ([screenshot](../screenshots/d15-s04b-application-security-group.png))
- D15-S04c – Database SG: MySQL 3306 only from application SG. ([screenshot](../screenshots/d15-s04c-database-security-group.png))
- D15-S04d – EC2 IAM role: instance profile, SSM/CloudWatch and scoped parameter permissions. ([screenshot](../screenshots/d15-s04d-ec2-iam-role.png))
- D15-S04f – RDS connectivity, Publicly accessible: No, database SG, port and subnet group. ([screenshot](../screenshots/d15-s04f-private-rds.png))
- D15-S04g – Parameter Store list showing four /gte/shop/ parameters; never decrypt or display password. ([screenshot](../screenshots/d15-s04g-parameter-store.png))
- D15-S05a – SNS topic gte-alerts with confirmed email subscription; mask email. ([screenshot](../screenshots/d15-s05a-sns-subscription.png))
- D15-S05b – CloudWatch alarm list with required alarms and actual states. ([screenshot](../screenshots/d15-s05b-cloudwatch-alarms.png))
- D15-S05 – CloudWatch dashboard gte-shop-dashboard showing request count, target 4XX and host health. ([screenshot](../screenshots/d15-s05-cloudwatch-dashboard.png))
- D15-S06a – Incident 1: browser failure (actual error or timeout). ([screenshot](../screenshots/d15-s06a-incident-1-http-timeout.png))
- D15-S06b – Incident 1: unhealthy target status after HTTP rule removed. ([screenshot](../screenshots/d15-s06b-incident-1-unhealthy-targets.png))
- D15-S06c – Incident 1: App SG with missing port 80 rule. ([screenshot](../screenshots/d15-s06c-incident-1-missing-ingress.png))
- D15-S06d – Incident 1: recovered website. ([screenshot](../screenshots/d15-s06d-incident-1-recovered-shop.png))
- D15-S06e – Incident 2: termination initiated for one application EC2 instance. ([screenshot](../screenshots/d15-s06e-incident-2-instance-termination.png))
- D15-S06f – Incident 2: ASG Activity history showing automatic replacement. ([screenshot](../screenshots/d15-s06f-incident-2-asg-replacement.png))
- D15-S06g – Incident 2: two healthy targets restored. ([screenshot](../screenshots/d15-s06g-incident-2-healthy-targets.png))
- D15-S06h – Incident 3: 504 Gateway Time-out. ([screenshot](../screenshots/d15-s06h-incident-3-gateway-timeout.png))
- D15-S06i – Incident 3: Apache error log and failing database connection test. ([screenshot](../screenshots/d15-s06i-incident-3-database-timeout.png))
- D15-S06j – Incident 3: website displaying products. ([screenshot](../screenshots/d15-s06j-incident-3-recovered-shop.png))
- D15-S08a – Billing Bills page showing the estimated bill summary. ([screenshot](../screenshots/d15-s08a-billing-estimate.png))
## 7. Validation / Testing

| Test | How tested | Result |
| --- | --- | --- |
| App lists RDS products through ALB | Open ALB DNS, check product names/prices against SELECT data (S03). | To verify: Pass / Fail |
| Multi-AZ EC2 and resilience | Check distinct AZs and two healthy targets; terminate one instance during authorized drill; confirm replacement and service recovery (S02/S06). | To verify: Pass / Fail |
| Alarms and email notifications | Review CloudWatch state/history and confirmed SNS email. Record observed notifications and any missing event (S05/S06). | To verify: Pass / Fail |
| All three incident repairs | Compare symptoms, restored rules, target status and app results; complete RCA (S06). | To verify: Pass / Fail |
| Security | Verify SG references, private RDS, no SSH, required IMDSv2, Parameter Store password encryption, S3 block public access. | To verify: Pass / Fail |
| Cleanup verified | Search tags and inspect relevant service consoles across regions (S07). | To verify: Pass / Fail |

### Incident root cause analysis (RCA)

Manager triggers each incident; record actual detection and recovery time, observed errors and results. The following are planned incident scenarios and expected fixes, not confirmed outcomes.

| Incident / time | Symptoms and diagnosis | Root cause / fix / prevention |
| --- | --- | --- |
| 1 – Website down<br>Detected: ______<br>Recovered: ______ | Failed HTTP responses or timeouts; check target health; inspect app SG ingress. Collect S06a–d. | Cause: App SG port 80 removed. Fix: restore HTTP 80 from ALB SG and retest. Prevention: review rule changes and monitor drift. |
| 2 – Server crashed<br>Detected: ______<br>Recovered: ______ | One EC2 terminated; check ASG Activity history, healthy host count and site, then replacement instance. Collect S06e–g/k. | Cause: simulated instance failure. Fix: ASG launches replacement automatically; diagnose launch failures if any. Prevention: multi-AZ ASG, health checks and tested launch template. |
| 3 – Database errors<br>Detected: ______<br>Recovered: ______ | App DB error; inspect Apache log and test TCP 3306 from EC2. Check DB SG and RDS state. Collect S06h–j. | Cause: RDS SG MySQL ingress changed. Fix: restore 3306 from App SG; retest DB and page. Prevention: restricted SG references, change review and target 5XX alert. |

### Operations runbook – handover

| Operation | Procedure | Verification / caution |
| --- | --- | --- |
| Start / stop | Stop: set ASG minimum and desired to 0, wait for instance termination; stop RDS if supported. Start: start RDS, wait Available; restore ASG min/desired 2. | ALB/storage may still cost while stopped. RDS may automatically restart after AWS stop limit. |
| Scale | ASG → Edit desired/min/max; stay within authorized limits. Keep target tracking at 70% CPU. | Check Activity and target health; review cost. |
| Back up DB | RDS → Databases → Actions → Take snapshot; label/date it. | Wait Available; snapshot storage may cost. |
| Restore DB | RDS → Snapshots → Restore snapshot to a new private database with DB SG. Update /gte/shop/db-host and refresh app instances. | Verify product data and app; retain old DB until approved cutover. |
| Rotate DB password | Create approved maintenance/change plan; modify RDS password, update SecureString without logging secret, refresh instances and verify. | Possible brief errors during lab rotation; production use staged app credentials/Secrets Manager. |
| Deploy new app version | Create a new launch template version; ASG → Instance refresh with sufficient healthy capacity and rollback plan. | Verify health and app data; roll back to prior version if needed. |
| Check alarms and logs | CloudWatch dashboard/alarms and SNS history; Session Manager → Apache error log and cloud-init log. | Record actual alarm email and times. |
| Cleanup | Follow Section 8 after approval and capture billing evidence. | No unintended resources remain. |

## 8. Rollback and cleanup

Restore the known-good SG rules, database configuration, and launch template before cleanup if a deployment or drill fails. Obtain manager approval, gather screenshots, confirm no required data will be deleted, and remove only owned lab resources. For CloudFormation-managed resources, delete the owning stack in dependency order rather than deleting managed resources manually.

| Order / service | Cleanup action | Expected result |
| --- | --- | --- |
| 1 – ASG / EC2 | EC2 → Auto Scaling Groups → gte-asg-shop-day15 → Delete; wait for termination. Check all app instances are terminated. | No running app instances. |
| 2 – ALB / target group | EC2 → Load Balancers → delete gte-alb-shop-day15; then Target Groups → delete gte-tg-shop-day15. | No lab ALB/TG. |
| 3 – RDS | RDS → Databases → gte-rds-shop → Actions → Delete; no final snapshot and no retained automated backups only if manager agrees; acknowledge permanent deletion. | RDS deleted; no ongoing compute. |
| 4 – Snapshots / EBS | RDS → Snapshots/Automated backups; remove unneeded lab snapshots and backups. EC2 → Volumes/Snapshots → remove unused lab storage; check AMIs if created. | No unintended retained billable storage. |
| 5 – S3 | S3 → bucket → Empty including versions and delete markers; then Delete bucket. | No unneeded object versions or bucket. |
| 6 – CloudWatch | Delete gte-shop-* alarms and dashboard, unneeded log groups. Target tracking alarms are managed by ASG; remove policy/ASG first. | No unwanted alarms/dashboard/logs. |
| 7 – Config / template | Delete four /gte/shop/* parameters; delete unused Day 15 launch template/version and role/policy if not retained. | No obsolete configuration. |
| 8 – Networking | Delete unused DB subnet group, then unused SGs after dependent resources/interfaces are gone; remove unneeded endpoints, routes, subnets, IGW and VPC. | No unused training network. |
| 9 – CloudFormation / earlier labs | Remove remaining training stacks and their dependencies if approved; inspect Day 1–14 resources including Lambda, API Gateway, DynamoDB, EventBridge schedules, CloudFront, S3, EC2, RDS and EBS. | No unintended training resources in any region. |
| 10 – Verification | Tag Editor: all regions/all supported resources, Project=GTE-Training; Search. Also inspect EC2 Global View and individual service consoles. Capture S07. | Empty result or documented intentionally retained resources. |
| 11 – Billing | Billing → Bills and Credits; capture S08 with 15-day spend, service details and credits; note billing can be delayed. | Cost evidence recorded. |

Keep: IAM administrator and MFA, AWS Budgets, all SOPs and CloudFormation template files; SNS topic optional. Keep other resources only if manager requests. Tag Editor is not exhaustive; inspect untagged resources and all relevant regions.

## 9. Troubleshooting Log

| Issue / Error Message | Cause | Fix / Prevention |
| --- | --- | --- |
| SSM Connect unavailable | Role missing SSM policy, instance no public IP/route or agent not online. | Attach correct instance profile; verify AmazonSSMManagedInstanceCore, agent, DNS and HTTPS outbound. Allow registration time. |
| Auto Scaling instance requirements do not match AZ | Attribute-based selection incompatible with chosen AZ/type. | Use launch template t3.micro directly; verify subnet/AZ and instance eligibility. |
| ALB target unhealthy / timeout | HTTP rule missing, httpd not started, app user data failed, wrong health path. | Check App SG source, systemctl status httpd, curl localhost/health.html, cloud-init-output.log; fix launch template and refresh. |
| RDS ERROR 3159 / TLS error | Database requires secure transport or certificate verification fails. | Use MySQL TLS with AWS RDS CA bundle; verify hostname and CA. Do not disable secure transport. |
| Database temporarily unavailable | DB SG, host, credentials, table or TLS are incorrect. | Check RDS status and SG; test port and query over TLS; inspect Apache error_log; correct Parameter Store and refresh. |
| CloudWatch insufficient data / no email | Metric dimensions, data delay, missing data behavior or SNS confirmation. | Verify exact dimension, period, alarm history and confirmed subscription. Note actual outcome. |
| AWS blocks ALB/RDS or asks for upgrade | Account restriction, quotas or credit eligibility. | Stop and contact manager; do not upgrade without approval. |
| Cannot delete TargetTracking alarm | Alarm managed by ASG scaling policy. | Remove policy/ASG first; wait, then check remaining alarms. |
| Resource still listed after delete | Deleting state, dependencies, retained versions/backups or other region. | Wait for completion; inspect dependencies, retained data and region; recheck tags and billing. |

## 10. Cost

AWS region: ap-south-1 (Mumbai). Estimated Day 15 expenditure from the trainee pack: USD 1–2 if resources are removed on the same day. This is a planning estimate, not an actual AWS invoice.

Potential cost drivers: 2–4 EC2 instances, public IPv4, EBS, ALB usage, RDS instance/storage/backup, CloudWatch alarms/dashboard/logs, S3 storage/requests, and data transfer. Costs or credit coverage depend on the account.

Training budget: USD 100 AWS credits; target total spending below USD 15. No NAT Gateways or large instance sizes without approval.

| Cost evidence | Actual measurement | Notes |
| --- | --- | --- |
| Day 15 usage duration | ________ hours | Record creation/deletion times |
| Day 15 reported spend | USD ________ | From Bills/Cost Explorer |
| Total 15-day reported spend | USD ________ | Service breakdown from Bills |
| Remaining credits | USD ________ | From Credits page |
| Billing checked on | Date/time ________ | Capture D15-S08; billing delay possible |

## 11. Knowledge Check Answers

## 1. Walk through a user request from browser to database.

The browser sends HTTP to the ALB DNS. The ALB forwards the request to a healthy EC2 instance in the ASG. Apache/PHP retrieves DB settings from the instance configuration created from SSM Parameter Store and connects to RDS MySQL over TLS on port 3306. MySQL returns the products, PHP renders HTML and the ALB sends the response back to the browser.

## 2. Which single failure would still take the app down? How would you remove it?

The Single-AZ RDS instance is a single point of failure for database-backed product requests. I would use Multi-AZ RDS with automatic failover, automated backups and restore testing. I would also reduce dependence on any single application component and monitor failover behavior.

## 3. How would you deploy a new app version with no downtime?

I would create a new launch template version, keep healthy application capacity while rolling replacements with ASG Instance Refresh, validate each target through the ALB health check and monitor error rates. Use an appropriate minimum healthy percentage, enough spare capacity and a tested rollback to the prior version. For production, blue/green deployment can reduce risk further.

## 4. What would you change before going to production?

Enable HTTPS with a managed certificate, redirect HTTP to HTTPS, use AWS WAF, put app instances in private subnets with approved NAT or VPC endpoints, use Multi-AZ RDS, backups and restore drills, dedicated least-privilege DB credentials, secret rotation, stronger TLS verification, logging, CI/CD, and infrastructure as code.

## 5. What did the 15 days cost and where did the money go?

The total must be taken from the actual Billing summary (Section 10 and D15-S08). Likely cost drivers are EC2/EBS, public IPv4, ALB, RDS/storage and snapshots, S3 and CloudWatch. I would compare the exact service-level charges with the training target and verify remaining credits.

## 12. Lessons Learned and References

Designed a two-tier architecture across two Availability Zones and understood ALB routing and Auto Scaling self-healing.

Applied security group chaining, private RDS, IAM instance profiles, IMDSv2 and secure configuration via Parameter Store.

Practiced troubleshooting website availability, instance replacement and database connectivity using target health, logs and monitoring.

Understood alarm design, SNS confirmation, cost visibility, cleanup dependencies, and the importance of documenting recovery evidence.

Future improvements: private application tier, HTTPS, WAF, Multi-AZ RDS, least-privilege DB user, secret rotation, automated backups and CI/CD.

References: AWS Trainee Pack Day 15, Parts A–C (October 2026); AWS Day 1 SOP format; AWS EC2, Elastic Load Balancing, EC2 Auto Scaling, RDS MySQL, Systems Manager Parameter Store, CloudWatch, SNS, S3, Billing and Cost Management documentation.

### 10-minute manager presentation outline

| Time | Topic | Evidence |
| --- | --- | --- |
| 0–2 min | Business objective and architecture | D15-S01 |
| 2–4 min | Working app, ALB/ASG and DB | D15-S02, S03 |
| 4–5 min | Security and monitoring | D15-S04, S05 |
| 5–8 min | Three incidents, diagnosis and recovery | D15-S06 and RCA |
| 8–10 min | Costs, cleanup, lessons and production roadmap | D15-S07, S08 |


### Appendix A – Scoped EC2 Parameter Store policy

IAM → Roles → gte-role-ec2-day15 → Add permissions → Create inline policy → JSON. Replace YOUR_ACCOUNT_ID locally. Keep the account ID masked in screenshots. Attach AmazonSSMManagedInstanceCore and CloudWatchAgentServerPolicy separately.

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Action": ["ssm:GetParameter", "ssm:GetParameters"],
    "Resource":
      "arn:aws:ssm:ap-south-1:YOUR_ACCOUNT_ID:parameter/gte/shop/*"
  }]
}
```

### Appendix B – EC2 launch template user data

Paste into Advanced details → User data for the Day 15 launch template. Example for Amazon Linux 2023 and default SSM managed key. The code is a reference implementation; verify package availability and the TLS configuration in the actual lab. It writes DB configuration outside the document root and does not hard-code the password; the lab uses admin, but production should use a dedicated read-only user.

```bash
#!/bin/bash
set -euo pipefail
dnf install -y httpd php php-mysqlnd mariadb105
mkdir -p /etc/gte-shop
chmod 750 /etc/gte-shop
chown root:apache /etc/gte-shop
REGION="ap-south-1"
DB_HOST=$(aws ssm get-parameter --name /gte/shop/db-host \
  --region "$REGION" --query Parameter.Value --output text)
DB_USER=$(aws ssm get-parameter --name /gte/shop/db-user \
  --region "$REGION" --query Parameter.Value --output text)
DB_PASS=$(aws ssm get-parameter --name /gte/shop/db-password \
  --with-decryption --region "$REGION" \
  --query Parameter.Value --output text)
DB_NAME=$(aws ssm get-parameter --name /gte/shop/db-name \
  --region "$REGION" --query Parameter.Value --output text)
export DB_HOST DB_USER DB_PASS DB_NAME
umask 027
php -r '
$config = [
  "host" => getenv("DB_HOST"),
  "user" => getenv("DB_USER"),
  "password" => getenv("DB_PASS"),
  "database" => getenv("DB_NAME")
];
file_put_contents("/etc/gte-shop/db.php",
  "<?php return " . var_export($config, true) . ";");
'
chown root:apache /etc/gte-shop/db.php
chmod 640 /etc/gte-shop/db.php
unset DB_PASS
umask 022
# Download AWS RDS trust bundle for the encrypted connection.
curl -fsSL \
  https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem \
  -o /etc/gte-shop/rds-ca.pem
chown root:apache /etc/gte-shop/rds-ca.pem
chmod 640 /etc/gte-shop/rds-ca.pem
printf 'OK\n' > /var/www/html/health.html
cat > /var/www/html/index.php <<'EOF'
<?php
mysqli_report(MYSQLI_REPORT_ERROR | MYSQLI_REPORT_STRICT);
$config = require '/etc/gte-shop/db.php';
$products = []; $error = false;
try {
  $conn = mysqli_init();
  $conn->options(MYSQLI_OPT_CONNECT_TIMEOUT, 5);
  $conn->options(MYSQLI_OPT_SSL_VERIFY_SERVER_CERT, true);
  $conn->ssl_set(null, null, '/etc/gte-shop/rds-ca.pem',
    null, null);
  $conn->real_connect(
    $config['host'], $config['user'], $config['password'],
    $config['database'], 3306, null, MYSQLI_CLIENT_SSL
  );
  $result = $conn->query(
    "SELECT id, name, price FROM products ORDER BY id"
  );
  $products = $result->fetch_all(MYSQLI_ASSOC);
  $conn->close();
} catch (Throwable $e) {
  http_response_code(503);
  error_log("GTE-Shop DB error: " . $e->getMessage());
  $error = true;
}
?>
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>GTE-Shop</title>
<style>
body{font-family:Arial,sans-serif;background:#f1f5f9;
margin:40px;color:#172554}
.product{background:#fff;padding:16px;margin:12px 0;
border-radius:8px}
</style>
</head>
<body>
<h1>GTE-Shop</h1>
<p>AWS Day 15 Capstone Project</p>
<p>Server: <?= htmlspecialchars(gethostname()) ?></p>
<?php if ($error): ?>
<p>Database temporarily unavailable.</p>
<?php else: ?>
<p>Database connected successfully.</p>
<?php foreach ($products as $product): ?>
<div class="product">
<h2><?= htmlspecialchars($product['name']) ?></h2>
<p>Price: INR <?= htmlspecialchars($product['price']) ?></p>
</div>
<?php endforeach; endif; ?>
</body></html>
EOF
if systemctl list-unit-files php-fpm.service | grep -q php-fpm; then
  systemctl enable --now php-fpm
fi
systemctl enable --now httpd
systemctl restart httpd
```

### Appendix C – Create and verify the products table

Open an EC2 Session Manager terminal (Linux shell, not Windows CMD). Query the RDS host and connect using the RDS trust bundle. Enter the password at the prompt; do not include it in commands or screenshots.

```bash
DB_HOST=$(aws ssm get-parameter --name /gte/shop/db-host \
  --region ap-south-1 --query Parameter.Value --output text)
sudo mysql -h "$DB_HOST" -u admin -p \
  --ssl-ca=/etc/gte-shop/rds-ca.pem --ssl-verify-server-cert
```

The command uses sudo to access the protected certificate directory. Then execute SQL:

```sql
CREATE DATABASE IF NOT EXISTS gteshop;
USE gteshop;
CREATE TABLE IF NOT EXISTS products (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL,
  price DECIMAL(10,2) NOT NULL
);
INSERT INTO products (name, price) VALUES
('Laptop', 45000.00),
('Wireless Mouse', 799.00),
('Mechanical Keyboard', 2499.00),
('Headphones', 1999.00),
('USB Drive', 599.00);
SELECT * FROM products;
EXIT;
```

Run the INSERT only once to avoid duplicates. Capture D15-S03a after SELECT displays product rows.

### Appendix D – Verification and incident commands

Run in the Linux SSM session (not Windows CMD):

```bash
sudo systemctl status httpd
curl -i http://localhost/health.html
curl -i http://localhost/index.php
sudo tail -n 100 /var/log/cloud-init-output.log
sudo tail -n 50 /var/log/httpd/error_log
DB_HOST=$(aws ssm get-parameter --name /gte/shop/db-host \
  --region ap-south-1 --query Parameter.Value --output text)
timeout 5 bash -c "echo > /dev/tcp/$DB_HOST/3306"
echo $?
```

A TCP timeout can indicate network/SG blockage; exit status 124 typically means the timeout command expired. TCP success proves port connectivity only, not database authentication. Test the app and SQL after restoring the DB SG. Never print decrypted credentials in logs or captures.

