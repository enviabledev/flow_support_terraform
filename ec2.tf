# ============================================================================
# EC2 INSTANCE
# Runs Docker Compose with backend + PostgreSQL, same as local dev
# ============================================================================

resource "aws_instance" "app" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  key_name               = var.ssh_key_name
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.app.id]

  # 20GB root volume (free tier includes 30GB)
  root_block_device {
    volume_size           = 30
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = false # Keep data if instance is terminated
  }

  user_data = base64encode(templatefile("${path.module}/user_data.sh", {
    db_password            = var.db_password
    twilio_account_sid     = var.twilio_account_sid
    twilio_auth_token      = var.twilio_auth_token
    twilio_whatsapp_number = var.twilio_whatsapp_number
    jwt_secret             = var.jwt_secret
  }))

  tags = {
    Name = "${var.project_name}-server"
  }
}

# Elastic IP -- keeps the same public IP if you restart the instance
resource "aws_eip" "app" {
  instance = aws_instance.app.id
  domain   = "vpc"

  tags = { Name = "${var.project_name}-eip" }
}
