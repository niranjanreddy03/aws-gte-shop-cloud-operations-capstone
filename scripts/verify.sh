#!/bin/bash
# Run in an authorized lab EC2 SSM session. No credentials printed.
sudo systemctl status httpd
curl -i http://localhost/health.html
curl -i http://localhost/index.php
sudo tail -n 100 /var/log/cloud-init-output.log
sudo tail -n 50 /var/log/httpd/error_log
DB_HOST=$(aws ssm get-parameter --name /gte/shop/db-host \
  --region ap-south-1 --query Parameter.Value --output text)
timeout 5 bash -c "echo > /dev/tcp/$DB_HOST/3306"
echo $?

