Grafana
=======

Deploys Grafana as part of the Eclipse SLM stack and registers it in Consul.

The role wraps the external [`eclipse-slm.grafana`](https://github.com/eclipse-slm/slm-ansible-role-grafana) role and sets it up for SLM:

- Grafana `13.2`, run as the `grafana` service in the SLM compose project (compose file `grafana.yml`)
- A Prometheus datasource (`http://prometheus:9090`, uid `prometheus`) set as the default and not editable
- Loki `3.7.10` for log storage
- Grafana Alloy `v1.22.0`, which collects the logs of the Docker containers and sends them to Loki
- Served from the sub path `/grafana` (`grafana_root_url`), which matches the Traefik route `PathPrefix(`/grafana`)`
- Login via Keycloak (Grafana Generic OAuth): a confidential Keycloak client `grafana` is created in the realm `ENV.KEYCLOAK.REALM` with a `groups` and a realm `roles` mapper. Users with the realm role `slm-admin` become Grafana `Admin`, all others `Viewer`
- A Consul service `grafana` (address `grafana`, port `3000`) with the tags `monitoring`, `grafana` and `exposed`, and a health check on `http://grafana:3000/grafana/api/health`

Requirements
------------

- Docker and Docker Compose on the target host
- A running Consul instance (`eclipse.slm.consul`)
- A running Keycloak instance (`eclipse.slm.keycloak`, behind `eclipse.slm.traefik`) when `grafana_keycloak_enabled` is `true`
- A running Prometheus instance reachable as `prometheus:9090` on the compose network (`eclipse.slm.monitoring`)
- The `INSTALL_DIRECTORY` environment variable set on the controller. Grafana configuration is written to `<INSTALL_DIRECTORY>/config/grafana`.

Install the external roles with:

    ansible-galaxy install -r roles/grafana/requirements.yml

Role Variables
--------------

Defaults ([defaults/main.yml](defaults/main.yml)):

| Variable                               | Default                                                    | Description                                              |
|----------------------------------------|------------------------------------------------------------|----------------------------------------------------------|
| `grafana_root_url`                     | `https://<SLM_HOSTNAME>/grafana/`                          | Public URL of Grafana, also used for the OAuth redirect  |
| `grafana_keycloak_enabled`             | `true`                                                     | Configure Keycloak as OAuth provider                     |
| `grafana_keycloak_client`              | client `grafana`, confidential, `groups` mapper            | Keycloak client definition (`eclipse-slm.keycloak_client`) |
| `grafana_keycloak_roles_claim`         | `roles`                                                    | Claim the realm roles are mapped into                    |
| `grafana_keycloak_role_attribute_path` | `slm-admin` → `Admin`, else `Viewer`                       | JMESPath that maps the token to a Grafana org role       |

The role asserts that these inputs are set:

| Variable                     | Description                                         |
|------------------------------|-----------------------------------------------------|
| `INSTALL_DIRECTORY` (env)    | Installation directory of SLM on the controller     |
| `ENV.COMPOSE_PROJECT_NAME`   | Name of the Docker Compose project                  |
| `_store_compose_dir`         | Directory where the compose files are stored        |
| `ENV.CONSUL.SCHEME.INTERNAL` | Scheme of the Consul instance                       |
| `ENV.CONSUL.HOST.INTERNAL`   | Host of the Consul instance                         |
| `ENV.CONSUL.PORT.INTERNAL`   | Port of the Consul instance                         |
| `_consul_token`              | Token used to register the service in Consul        |
| `ENV.KEYCLOAK.*`, `keycloak.url.*` | Keycloak URLs, realm and admin credentials (only with `grafana_keycloak_enabled`) |

The `ENV` structure is provided by the `eclipse.slm.env` role. Whether the installer runs this role is controlled by `ENV.GRAFANA.ENABLED` (default `true` in `eclipse.slm.env`).

**Note:** The Grafana admin password is set to `admin` in [tasks/main.yml](tasks/main.yml). Change it after the first login.

Dependencies
------------

From [requirements.yml](requirements.yml):

- [`eclipse-slm.grafana`](https://github.com/eclipse-slm/slm-ansible-role-grafana): deploys Grafana, Loki and Alloy
- [`eclipse-slm.consul_client`](https://github.com/eclipse-slm/slm-ansible-role-consul-client): registers the service in Consul
- [`eclipse-slm.keycloak_client`](https://github.com/eclipse-slm/slm-ansible-role-keycloak-client): creates the Keycloak client for Grafana

Roles from this collection that must run first: `eclipse.slm.env`, `eclipse.slm.consul`, `eclipse.slm.traefik`, `eclipse.slm.keycloak` and `eclipse.slm.monitoring`.

Example Playbook
----------------

In [playbooks/install.yml](../../playbooks/install.yml) the role is included after `eclipse.slm.monitoring`:

    - { name: "eclipse.slm.grafana", when: "{{ (ENV.GRAFANA.ENABLED | bool) | default(false) }}" }

On its own:

    - hosts: slm
      become: true
      tasks:
        - name: Deploy Grafana
          ansible.builtin.include_role:
            name: eclipse.slm.grafana
          vars:
            _consul_token: "{{ ENV.CONSUL.MASTER_TOKEN }}"
            _store_compose_dir: "/install/deployment"

Testing
-------

A Molecule scenario is available in [molecule/default](molecule/default). It runs on KubeVirt by default (`MOLECULE_DRIVER: kubevirt`) and sets up env, Vault, Consul, Traefik, Keycloak and monitoring before it runs this role:

    cd roles/grafana
    molecule test

License
-------

MIT-0
