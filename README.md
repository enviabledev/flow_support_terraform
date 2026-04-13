# Enviable WhatsApp App -- AWS EC2 Deployment

## Architecture

```
WhatsApp User
    |
    v
Twilio
    |
    v
EC2 Instance (t4g.micro)
    |-- Docker: Node.js backend (port 80)
    |-- Docker: PostgreSQL 16
    |-- Elastic IP (permanent public IP)
    |
    v
Flutter App connects to Elastic IP
```

No ALB. No NAT Gateway. No Fargate. Just one box running Docker Compose.

## Monthly Cost

| Resource                    | Cost            |
|-----------------------------|-----------------|
| EC2 t4g.micro               | $0 (free tier) or ~$7 |
| Elastic IP (attached)       | $0              |
| EBS 20GB gp3                | ~$1.60          |
| Data transfer (first 100GB) | $0              |
| **Total**                   | **~$2-9/month** |

Plus Twilio's $0.005 per message.

## Prerequisites

1. AWS CLI installed and configured: `aws configure`
2. Terraform installed (v1.5+)
3. An EC2 key pair for SSH access

## Setup

### 1. Create an SSH key pair (if you don't have one)

```bash
aws ec2 create-key-pair \
  --key-name enviable-key \
  --query 'KeyMaterial' \
  --output text \
  --region eu-west-1 > ~/.ssh/enviable-key.pem

chmod 400 ~/.ssh/enviable-key.pem
```

### 2. Configure variables

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit terraform.tfvars with your values. Get your IP from whatismyip.com.

### 3. Deploy

```bash
terraform init
terraform plan
terraform apply
```

Takes about 2-3 minutes. When done, you'll see your server IP and all the commands you need.

### 4. Copy backend code to the server

```bash
scp -i ~/.ssh/enviable-key.pem -r ./backend/* ec2-user@<SERVER_IP>:~/enviable-whatsapp/backend/
```

### 5. Add webhook URL to .env

```bash
ssh -i ~/.ssh/enviable-key.pem ec2-user@<SERVER_IP>
echo "WEBHOOK_BASE_URL=http://<SERVER_IP>" >> ~/enviable-whatsapp/backend/.env
```

### 6. Deploy the app

```bash
~/deploy.sh
```

### 7. Configure Twilio webhooks

In Twilio Console, go to Messaging -> WhatsApp Senders -> your number:

- Webhook URL: `http://<SERVER_IP>/webhooks/twilio/incoming`
- Status callback: `http://<SERVER_IP>/webhooks/twilio/status`

### 8. Update Flutter app

Set `prodBaseUrl` to `http://<SERVER_IP>` in your Flutter app config.

## Daily Operations

```bash
# SSH in
ssh -i ~/.ssh/enviable-key.pem ec2-user@<SERVER_IP>

# View logs
cd ~/enviable-whatsapp && docker-compose logs -f api

# Restart
cd ~/enviable-whatsapp && docker-compose restart

# Redeploy after code changes
# (from your Mac, copy new code then run deploy)
scp -i ~/.ssh/enviable-key.pem -r ./backend/* ec2-user@<SERVER_IP>:~/enviable-whatsapp/backend/
ssh -i ~/.ssh/enviable-key.pem ec2-user@<SERVER_IP> "~/deploy.sh"

# Database backup
ssh -i ~/.ssh/enviable-key.pem ec2-user@<SERVER_IP> \
  "docker exec enviable-db pg_dump -U enviable_admin enviable_whatsapp > ~/backup_$(date +%Y%m%d).sql"
```

## Adding HTTPS Later (Optional)

If you get a domain, SSH in and run:

```bash
sudo dnf install -y certbot
sudo certbot certonly --standalone -d whatsapp.yourdomain.com
```

Then add nginx as a reverse proxy in docker-compose.yml.

## Destroy Everything

```bash
cd terraform
terraform destroy
```
