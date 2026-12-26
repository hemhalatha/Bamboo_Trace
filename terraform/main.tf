terraform {
  required_version = ">= 1.4.0"
}

variable "ssh_target" {
  description = "Trusted OpenSSH host alias or user@host for the existing Azure VM."
  type        = string
  validation {
    condition     = can(regex("^([a-zA-Z0-9_][a-zA-Z0-9_.-]*@)?[a-zA-Z0-9][a-zA-Z0-9.-]*$", var.ssh_target))
    error_message = "Use an SSH alias or user@host without options."
  }
}

variable "ssh_key_path" {
  description = "Optional local OpenSSH identity file path. The private key stays on the workstation."
  type        = string
  default     = ""
}

variable "repo_dir" {
  description = "Existing VM checkout under the SSH user's home directory."
  type        = string
  default     = "Bamboo_Trace"
  validation {
    condition     = can(regex("^[a-zA-Z0-9_][a-zA-Z0-9_.-]*(/[a-zA-Z0-9_][a-zA-Z0-9_.-]*)*$", var.repo_dir))
    error_message = "Use a relative directory under the SSH user's home."
  }
}

# Always run on apply, including recovery after a VM restart or manual stop.
resource "terraform_data" "deployment" {
  triggers_replace = timestamp()

  provisioner "local-exec" {
    interpreter = concat(
      ["ssh", "-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=yes"],
      var.ssh_key_path == "" ? [] : ["-o", "IdentitiesOnly=yes", "-i", pathexpand(var.ssh_key_path)],
      [var.ssh_target]
    )
    command = <<-EOT
      set -eu
      cd "$HOME/${var.repo_dir}"
      exec 9>.git/bambootrace-deploy.lock
      flock -n 9
      test "$(git branch --show-current)" = main
      git diff --quiet HEAD --
      git pull --ff-only origin main
      test "$(git rev-parse HEAD)" = "$(git rev-parse FETCH_HEAD)"
      bash scripts/deploy.sh
    EOT
  }
}
