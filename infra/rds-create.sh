#!/bin/bash
# Creación de RDS-KS (MySQL Multi-AZ) con AWS CLI en el Learner Lab.
# Reemplazar CAMBIAR_PASSWORD antes de ejecutar (no publicar la contraseña real).

aws rds create-db-instance \
  --db-instance-identifier rds-ks \
  --engine mysql \
  --db-instance-class db.t3.micro \
  --allocated-storage 20 \
  --storage-type gp3 \
  --master-username admin \
  --master-user-password 'CAMBIAR_PASSWORD' \
  --db-name appdb \
  --multi-az \
  --db-subnet-group-name dbsubnet-ks \
  --vpc-security-group-ids sg-0910921aed21f689b \
  --no-publicly-accessible \
  --backup-retention-period 7 \
  --storage-encrypted \
  --no-deletion-protection \
  --tags Key=Name,Value=RDS-KS \
  --region us-east-1

# Verificar estado, endpoint y Multi-AZ:
# aws rds describe-db-instances --db-instance-identifier rds-ks \
#   --query "DBInstances[0].[DBInstanceStatus,Endpoint.Address,MultiAZ]" --output text
