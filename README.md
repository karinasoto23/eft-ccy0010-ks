# EFT Soluciones Cloud (CCY0010) – Arquitectura web de 3 capas en AWS

**Estudiante:** Karina Soto Muñoz · Iniciales de nomenclatura: **KS**
**Entorno:** AWS Academy Learner Lab · Región `us-east-1` (Norte de Virginia)
**URL del sitio (ALB):** http://ALB-KS-1580215844.us-east-1.elb.amazonaws.com

> El sitio solo está disponible mientras la sesión del Learner Lab esté activa.

## Arquitectura

![Diagrama de arquitectura](docs/diagrama.png)

| Capa | Servicio | Recurso (Name tag) | Ubicación |
|---|---|---|---|
| Presentación | Application Load Balancer | `ALB-KS` | Subredes públicas 1a y 1b |
| Aplicación | EC2 + Auto Scaling Group | `ASG-KS`, `LT-KS`, `EC2-WEB-KS` | Subredes públicas 1a y 1b |
| Datos | Amazon RDS MySQL 8.4 Multi-AZ | `RDS-KS` (`rds-ks`) | Subredes privadas 1a y 1b |
| Estáticos | Amazon S3 | `S3-KS` (`s3-ks-estaticos-2611`) | Servicio regional |

### Red (VPC-KS · 10.0.0.0/16)

| Subred | AZ | CIDR | Tabla de ruteo |
|---|---|---|---|
| KS-subnet-public1-us-east-1a | us-east-1a | 10.0.1.0/24 | KS-rtb-public (0.0.0.0/0 → KS-igw) |
| KS-subnet-public2-us-east-1b | us-east-1b | 10.0.2.0/24 | KS-rtb-public (0.0.0.0/0 → KS-igw) |
| KS-subnet-private1-us-east-1a | us-east-1a | 10.0.11.0/24 | KS-rtb-private1-us-east-1a (local + KS-vpce-s3) |
| KS-subnet-private2-us-east-1b | us-east-1b | 10.0.12.0/24 | KS-rtb-private2-us-east-1b (local + KS-vpce-s3) |

### Security Groups (menor privilegio)

| SG | Entrada | Origen |
|---|---|---|
| SG-ALB-KS | HTTP 80 | 0.0.0.0/0 |
| SG-WEB-KS | HTTP 80 | SG-ALB-KS |
| SG-WEB-KS | SSH 22 | IP de la administradora (/32) |
| SG-RDS-KS | MySQL 3306 | SG-WEB-KS |

## Contenido del repositorio

```
app/index.php            Página principal: lee y escribe en RDS, carga estáticos desde S3
app/health.html          Health check del ALB / Target Group TG-KS
infra/user-data.sh       Script de arranque del Launch Template LT-KS
infra/rds-create.sh      Comando AWS CLI usado para crear RDS-KS (Multi-AZ)
infra/bucket-policy.json Política del bucket S3 (solo s3:GetObject sobre static/*)
sql/schema.sql           Tabla de la aplicación
static/styles.css        Hoja de estilos alojada en S3 (static/)
docs/diagrama.png        Diagrama de arquitectura
```

## Despliegue (resumen)

1. Crear VPC-KS con el asistente "VPC y más": 2 AZ, 2 subredes públicas, 2 privadas, sin NAT Gateway, endpoint Gateway de S3.
2. Habilitar IPv4 pública automática en las subredes públicas.
3. Crear los Security Groups SG-ALB-KS → SG-WEB-KS → SG-RDS-KS.
4. Crear el bucket S3, subir `static/` y aplicar `infra/bucket-policy.json`.
5. Crear el DB subnet group `dbsubnet-ks` (subredes privadas) y la base con `infra/rds-create.sh`.
6. Crear el Launch Template LT-KS (Amazon Linux 2023, t3.micro, SG-WEB-KS) con `infra/user-data.sh`.
7. Crear el Target Group TG-KS (health check `/health.html`) y el ALB-KS (HTTP:80 → TG-KS).
8. Crear el ASG-KS (mín. 2, deseada 2, máx. 4) en las subredes públicas, asociado a TG-KS, con política de seguimiento de destino CPU 50%.

> Seguridad: las credenciales reales **no** se publican en este repositorio. En `infra/` aparecen como `CAMBIAR_PASSWORD` y `CAMBIAR_ENDPOINT_RDS`. Mejora propuesta: almacenarlas en AWS Secrets Manager.
