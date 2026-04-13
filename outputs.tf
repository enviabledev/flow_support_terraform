# ============================================================================
# OUTPUTS
# ============================================================================

output "server_ip" {
  description = "Public IP of your server"
  value       = aws_eip.app.public_ip
}

output "ssh_command" {
  description = "SSH into the server"
  value       = "ssh -i ~/.ssh/${var.ssh_key_name}.pem ec2-user@${aws_eip.app.public_ip}"
}

output "app_url" {
  description = "Backend URL -- use in Flutter app as prodBaseUrl"
  value       = "http://${aws_eip.app.public_ip}"
}

output "twilio_incoming_webhook" {
  description = "Set this in Twilio console as incoming message webhook"
  value       = "http://${aws_eip.app.public_ip}/webhooks/twilio/incoming"
}

output "twilio_status_webhook" {
  description = "Set this in Twilio console as status callback"
  value       = "http://${aws_eip.app.public_ip}/webhooks/twilio/status"
}

output "next_steps" {
  value = <<-EOT

    === DEPLOYMENT STEPS ===

    1. SSH into the server:
       ssh -i ~/.ssh/${var.ssh_key_name}.pem ec2-user@${aws_eip.app.public_ip}

    2. Copy your backend code to the server:
       scp -i ~/.ssh/${var.ssh_key_name}.pem -r ./backend/* ec2-user@${aws_eip.app.public_ip}:~/enviable-whatsapp/backend/

    3. Deploy:
       ssh -i ~/.ssh/${var.ssh_key_name}.pem ec2-user@${aws_eip.app.public_ip} "~/deploy.sh"

    4. Set Twilio webhooks in the Twilio console:
       Incoming: http://${aws_eip.app.public_ip}/webhooks/twilio/incoming
       Status:   http://${aws_eip.app.public_ip}/webhooks/twilio/status

    5. Update Flutter app prodBaseUrl:
       http://${aws_eip.app.public_ip}

    6. Check logs:
       ssh -i ~/.ssh/${var.ssh_key_name}.pem ec2-user@${aws_eip.app.public_ip} "cd ~/enviable-whatsapp && docker-compose logs -f api"

  EOT
}
