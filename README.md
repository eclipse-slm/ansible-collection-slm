# Ansible Collection - eclipse.slm

## Summary

This is an Ansible collection named `eclipse.slm` (version 1.1.0) designed to manage the Eclipse SLM (Service Lifecycle Manager) application deployment and lifecycle.

### Structure

- **Namespace:** `eclipse`
- **Name:** `slm`
- **License:** GPL-2.0-or-later
- **Minimum ansible-core version:** 2.18 (`requires_ansible` in `meta/runtime.yml`); checked against ansible-core 2.22
  (image `ghcr.io/eclipse-slm/ansible:2.22.1`, Python 3.14). Since ansible-core 2.22 generated secrets such as the
  Consul master token are shown as `$REDACTED$` in the output; the token is stored in
  `<INSTALL_DIRECTORY>/deployment/.env`.
- **Secrets in the output:** the installer log is shown in the installer UI, so tasks that handle passwords, tokens or
  client secrets run with `no_log`, and the printed `ENV` is masked (filter `eclipse.slm.mask_secrets`). For debugging,
  `-e slm_log_secrets=true` prints them again (also in the `eclipse-slm.*_client` roles); never share such a log.

### Main Components

1. **`env` Role** - The primary role in this collection that:
   - Reads environment variables (`SLM_VERSION`, `SLM_HOSTNAME`, `SLM_IP`, `INSTALL_DIRECTORY`)
   - Validates required inputs using Ansible's assert module
   - Supports custom configuration via optional `env.custom.yml` and `env.override.yml` files
   - Configures Docker Compose settings including Traefik reverse proxy and user management
   - Manages Docker image registries and logging configuration

2. **Playbooks:**
   - `install.yml` - Placeholder for SLM installation (currently incomplete)
   - `uninstall.yml` - Placeholder for SLM removal (currently incomplete)

3. **Testing Infrastructure:**
   - Uses **Molecule** with **Docker** for integration testing
   - Tests run on Ubuntu 24.04 container
   - Configured with environment variables for testing (hostname, IP, version)

### Current Status

The collection is in early development (v1.0.0) with the core `env` role implemented, but the main installation and uninstallation playbooks are still TODO placeholders.
