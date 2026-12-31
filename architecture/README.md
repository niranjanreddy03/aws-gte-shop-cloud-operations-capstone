# Architecture

The [diagram](gte-shop-architecture.png) is the proposed source design in the original capstone. Public traffic reaches an internet-facing ALB and is routed to EC2 instances across two public subnets. Private RDS is reachable through the application tier. The architecture includes monitoring, configuration, alerting and supporting services.

The application tier has multi-AZ capacity; the Single-AZ RDS instance is still a single point of failure. HTTPS, private app subnets and Multi-AZ database failover belong to the production roadmap.
