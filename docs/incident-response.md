# Incident response and troubleshooting

These are authorized training drills for the GTE-Shop lab, not steps to disrupt real systems. Collect symptoms, scope, timestamps, diagnostics, recovery evidence and preventive actions in the incident record.

## 1. Website down / unhealthy ALB targets

- Evidence: [504](../screenshots/d15-s06a-incident-1-http-timeout.png), [unhealthy targets](../screenshots/d15-s06b-incident-1-unhealthy-targets.png), [missing ingress](../screenshots/d15-s06c-incident-1-missing-ingress.png).
- Documented cause: application security group HTTP ingress removed.
- Recovery: restore TCP 80 from ALB security group only; check Apache, local health endpoint and target group health.
- Validate: [working shop](../screenshots/d15-s06d-incident-1-recovered-shop.png).
- Prevention: security-group change review, drift monitoring and host-health alarms.

## 2. EC2 termination

- Evidence: [termination](../screenshots/d15-s06e-incident-2-instance-termination.png), [ASG Activity](../screenshots/d15-s06f-incident-2-asg-replacement.png).
- Documented cause: controlled termination of one application instance.
- Recovery: Auto Scaling replaces the instance; review launch activity and target-group registration.
- Validate: [two healthy targets](../screenshots/d15-s06g-incident-2-healthy-targets.png).
- Prevention: two-AZ ASG, health checks, tested launch templates, capacity headroom.

## 3. Database connectivity failure

- Evidence: [gateway timeout](../screenshots/d15-s06h-incident-3-gateway-timeout.png), [logs and TCP test](../screenshots/d15-s06i-incident-3-database-timeout.png).
- Documented scenario: changed RDS MySQL ingress; Apache log records a timeout, and the corrected TCP test returns status 124.
- Recovery: restore MySQL TCP 3306 from App SG; check RDS status, TLS, credentials and query, then retest via the ALB.
- Validate: [products restored](../screenshots/d15-s06j-incident-3-recovered-shop.png).
- Prevention: scoped SG references, change review, target-5XX alerting and DB-aware monitoring.

Detection times, recovery durations and actual notification delivery were not recorded in the supplied SOP; no MTTR or uptime claims are made.
