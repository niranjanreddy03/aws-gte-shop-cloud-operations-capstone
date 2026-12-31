# Operations runbook

Use only the authorized lab resources in ap-south-1. Review the full [SOP](capstone-sop.md) before deployment or deletion.

## Daily verification

- Check RDS status, private connectivity and CloudWatch alarms.
- Review EC2/ASG activity and both AZs; confirm two healthy registered targets.
- Open the ALB DNS internally from the approved lab context and compare product records against MySQL SELECT output.
- Use Session Manager, not SSH. Run [verification commands](../scripts/verify.sh); do not log secrets.
- Confirm SNS subscription and check budget alerts; alert delivery and metric lag may vary.

## Operational tasks

| Task | Procedure | Verification |
|---|---|---|
| Stop/start lab | Set ASG min/desired to 0; stop RDS if supported. Start RDS and restore ASG min/desired 2 when ready. | ALB and storage may still accrue charges; stopped RDS may restart automatically. |
| Scale compute | Adjust desired/min/max within approved capacity; target tracking average CPU 70%. | Review Activity, target health and estimated cost. |
| Backup/restore | Take approved RDS snapshot; restore to a new private DB with the DB SG. Update DB host configuration and refresh app instances after review. | Compare product data; retain the old DB until approved cutover. |
| Rotate DB password | Follow maintenance plan; update RDS and SecureString without printing secrets; refresh instances. | Validate database-backed app; plan for possible temporary downtime. |
| Deploy new version | Create new launch template version. Use instance refresh with sufficient healthy capacity and rollback plan. | Healthy targets, app data and error rates; roll back if necessary. |

## Cleanup (only after authorization)

1. Capture evidence, confirm data retention and approval. Delete ASG and wait for lab instances to terminate.
2. Delete ALB, then target group.
3. Delete lab RDS only after deciding whether a snapshot or retained backup is required; verify deletion and inspect backups.
4. Inspect unused EBS/S3 objects, versions, snapshots and backups; remove only approved lab resources.
5. Delete lab alarms/dashboard, unused parameters, launch template and role where approved.
6. Delete unused subnet group/security groups, endpoints, subnets, routes, Internet Gateway and VPC in dependency order. Delete CloudFormation-managed resources through their owning stack.
7. Check tags and service consoles across all regions, including untagged resources. Record intentionally retained items and actual billing information.

Full cleanup is a documented procedure, not a confirmed outcome from the supplied screenshots.
