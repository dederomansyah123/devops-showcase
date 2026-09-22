# =============================================================================
# Terraform + Proxmox (SANITIZED, representative).
#
# Clones a cloud-init VM template, configures network/user, then bootstraps
# the host over SSH with file + remote-exec provisioners.
#
# NO secrets in this file. Supply them at apply time via environment
# variables (TF_VAR_pm_api_token_secret, TF_VAR_ci_password) or an
# untracked *.tfvars file (see .gitignore). Never commit terraform.tfstate —
# it contains rendered secrets.
# =============================================================================

terraform {
  required_providers {
    proxmox = {
      source  = "Telmate/proxmox"
      version = "3.0.2-rc03"
    }
  }
}

variable "pm_api_url" {
  type        = string
  description = "e.g. https://proxmox.example.internal:8006/api2/json"
}

variable "pm_api_token_id" {
  type        = string
  description = "e.g. root@pam!terraform"
}

variable "pm_api_token_secret" {
  type      = string
  sensitive = true
}

variable "target_node" {
  type = string
}

variable "ci_user" {
  type    = string
  default = "admin"
}

variable "ci_password" {
  type      = string
  sensitive = true
}

variable "ssh_public_key" {
  type        = string
  description = "path to your public key file"
}

variable "ssh_private_key" {
  type        = string
  sensitive   = true
  description = "path to your private key file"
}

variable "vm_ip" {
  type    = string
  default = "10.0.0.50/24"
}

variable "vm_gateway" {
  type    = string
  default = "10.0.0.1"
}

provider "proxmox" {
  pm_api_url          = var.pm_api_url
  pm_tls_insecure     = true
  pm_api_token_id     = var.pm_api_token_id
  pm_api_token_secret = var.pm_api_token_secret
}

resource "proxmox_vm_qemu" "app_vm" {
  name        = "app-node"
  target_node = var.target_node
  vmid        = 125

  clone      = "rocky-cloud-template" # a cloud-init-enabled template
  full_clone = true
  os_type    = "cloud-init"
  scsihw     = "virtio-scsi-single"
  boot       = "order=scsi0;ide2;net0"
  bootdisk   = "scsi0"

  memory  = 4096
  balloon = 4096

  cpu {
    cores   = 2
    sockets = 2
    type    = "host"
  }

  disk {
    type     = "disk"
    slot     = "scsi0"
    storage  = "local-lvm"
    size     = "70G"
    iothread = true
  }

  disk {
    type    = "cloudinit"
    storage = "local-lvm"
    slot    = "ide0"
  }

  network {
    id     = 0
    model  = "virtio"
    bridge = "vmbr0"
  }

  ipconfig0  = "ip=${var.vm_ip},gw=${var.vm_gateway}"
  ciuser     = var.ci_user
  cipassword = var.ci_password
  sshkeys    = file(var.ssh_public_key)
  agent      = 1
}

# Upload a bootstrap script, then run it on the new VM.
resource "null_resource" "bootstrap" {
  depends_on = [proxmox_vm_qemu.app_vm]

  connection {
    type        = "ssh"
    user        = var.ci_user
    host        = split("/", var.vm_ip)[0]
    private_key = file(var.ssh_private_key)
  }

  provisioner "file" {
    source      = "script.sh"
    destination = "/home/${var.ci_user}/script.sh"
  }

  provisioner "remote-exec" {
    inline = [
      "chmod +x /home/${var.ci_user}/script.sh",
      "sudo /home/${var.ci_user}/script.sh",
    ]
  }
}
