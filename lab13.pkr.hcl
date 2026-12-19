packer {
  required_version = ">= 1.16.0, < 2.0.0"
  required_plugins {
    qemu = {
      source  = "github.com/hashicorp/qemu"
      version = "= 1.1.8"
    }
    ansible = {
      source  = "github.com/hashicorp/ansible"
      version = "= 1.1.6"
    }
  }
}

variable "image_id" {
  type    = string
  default = "lab13-golovachev-231"
}
variable "qemu_prefix" {
  type    = string
  default = "/opt/homebrew"
}
variable "output_directory" {
  type    = string
  default = "artifacts/lab13"
}

locals {
  root = abspath(path.root)
}

source "qemu" "ubuntu_arm64" {
  qemu_binary          = "${var.qemu_prefix}/bin/qemu-system-aarch64"
  accelerator          = "hvf"
  machine_type         = "virt"
  cpu_model            = "host"
  cpus                 = 2
  memory               = 2048
  headless             = true
  disable_vnc          = true
  disk_image           = true
  iso_url              = "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-arm64.img"
  iso_checksum         = "file:https://cloud-images.ubuntu.com/noble/current/SHA256SUMS"
  disk_size            = "8G"
  format               = "qcow2"
  disk_interface       = "virtio"
  cdrom_interface      = "virtio-scsi"
  net_device           = "virtio-net-pci"
  skip_compaction      = true
  output_directory     = abspath(var.output_directory)
  vm_name              = "lab13.qcow2"
  ssh_username         = "ubuntu"
  ssh_private_key_file = "${local.root}/.local/lab_ed25519"
  ssh_timeout          = "10m"
  shutdown_command     = "sudo sh -c 'cloud-init clean --logs --seed --machine-id && rm -f /home/ubuntu/.ssh/authorized_keys /root/.ssh/authorized_keys /etc/ssh/ssh_host_* && sync && poweroff'"
  shutdown_timeout     = "5m"
  cd_label             = "cidata"
  cd_content = {
    "meta-data" = "instance-id: lab13-build\nlocal-hostname: lab13-build\n"
    "user-data" = <<-CLOUD
      #cloud-config
      users:
        - default
      ssh_pwauth: false
      ssh_authorized_keys:
        - ${trimspace(file("${local.root}/.local/lab_ed25519.pub"))}
    CLOUD
  }
  qemuargs = [
    ["-bios", "${var.qemu_prefix}/share/qemu/edk2-aarch64-code.fd"],
    ["-serial", "file:${local.root}/.state/build-console.log"]
  ]
}

build {
  name    = "lab13"
  sources = ["source.qemu.ubuntu_arm64"]
  provisioner "ansible" {
    command          = "ansible-playbook"
    playbook_file    = "${local.root}/ansible/image.yml"
    user             = "ubuntu"
    use_proxy        = false
    extra_arguments  = ["--extra-vars", "image_id=${var.image_id}", "--extra-vars", "ansible_python_interpreter=/usr/bin/python3"]
    ansible_env_vars = ["ANSIBLE_HOST_KEY_CHECKING=False"]
  }
}
