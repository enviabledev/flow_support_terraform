#!/bin/bash
set -e

# ============================================================================
# Bootstrap script -- runs once when the EC2 instance first launches
# Installs Docker, creates the project directory, writes config files
# ============================================================================

# Update system
dnf update -y

# Install Docker
dnf install -y docker git
systemctl enable docker
systemctl start docker

# Install Docker Compose
DOCKER_COMPOSE_VERSION="v2.29.1"
curl -L "https://github.com/docker/compose/releases/download/$${DOCKER_COMPOSE_VERSION}/docker-compose-linux-aarch64" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# Add ec2-user to docker group
usermod -aG docker ec2-user

# Create project directory
mkdir -p /home/ec2-user/enviable-whatsapp/backend
chown -R ec2-user:ec2-user /home/ec2-user/enviable-whatsapp

# Write the .env file
cat > /home/ec2-user/enviable-whatsapp/backend/.env << 'ENVEOF'
NODE_ENV=production
PORT=3000
DB_HOST=db
DB_PORT=5432
DB_NAME=enviable_whatsapp
DB_USER=enviable_admin
DB_PASSWORD=${db_password}
TWILIO_ACCOUNT_SID=${twilio_account_sid}
TWILIO_AUTH_TOKEN=${twilio_auth_token}
TWILIO_WHATSAPP_NUMBER=${twilio_whatsapp_number}
JWT_SECRET=${jwt_secret}
ENVEOF

# Fetch public IP from EC2 metadata and append WEBHOOK_BASE_URL
# Uses IMDSv2 (token-based) as required by Amazon Linux 2023
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
PUBLIC_IP=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/public-ipv4)

# Retry a few times in case the Elastic IP hasn't attached yet
for i in 1 2 3 4 5; do
  if [ -n "$PUBLIC_IP" ] && [ "$PUBLIC_IP" != "null" ]; then
    break
  fi
  sleep 10
  PUBLIC_IP=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/public-ipv4)
done

echo "WEBHOOK_BASE_URL=http://$PUBLIC_IP" >> /home/ec2-user/enviable-whatsapp/backend/.env

# Write docker-compose.yml
cat > /home/ec2-user/enviable-whatsapp/docker-compose.yml << 'COMPOSEEOF'
services:

  db:
    image: postgres:16-alpine
    container_name: enviable-db
    restart: always
    environment:
      POSTGRES_DB: enviable_whatsapp
      POSTGRES_USER: enviable_admin
      POSTGRES_PASSWORD: ${db_password}
    volumes:
      - pgdata:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U enviable_admin -d enviable_whatsapp"]
      interval: 5s
      timeout: 3s
      retries: 5

  api:
    build:
      context: ./backend
      dockerfile: Dockerfile
    container_name: enviable-api
    restart: always
    ports:
      - "80:3000"
    env_file:
      - ./backend/.env
    environment:
      DB_HOST: db
      DB_PORT: 5432
      DB_NAME: enviable_whatsapp
      DB_USER: enviable_admin
      DB_PASSWORD: ${db_password}
    depends_on:
      db:
        condition: service_healthy

volumes:
  pgdata:
COMPOSEEOF

chown -R ec2-user:ec2-user /home/ec2-user/enviable-whatsapp

# Write a simple deploy script
cat > /home/ec2-user/deploy.sh << 'DEPLOYEOF'
#!/bin/bash
cd /home/ec2-user/enviable-whatsapp
docker-compose down
docker-compose up -d --build
echo "Deployed. Check logs with: docker-compose logs -f api"
DEPLOYEOF
chmod +x /home/ec2-user/deploy.sh
chown ec2-user:ec2-user /home/ec2-user/deploy.sh

echo "Bootstrap complete. SSH in, copy your backend code, and run ~/deploy.sh"
