Grafana
=======

Deploys Grafana as part of the Eclipse SLM stack and registers it in Consul.

The role wraps the external [`eclipse-slm.grafana`](https://github.com/eclipse-slm/slm-ansible-role-grafana) role and sets it up for SLM:

- Grafana `13.2`, run as the `grafana` service in the SLM compose project (compose file `grafana.yml`)
- A Prometheus datasource (`http://prometheus:9090`, uid `prometheus`) set as the default and not editable
- Loki `3.7.10` for log storage
- Grafana Alloy `v1.22.0`, which collects the logs of the Docker containers and sends them to Loki
- A Consul service `grafana` (address `grafana`, port `3000`) with the tags `monitoring`, `grafana` and `exposed`, and a health check on `http://grafana:3000/api/health`

Requirements
------------

- Docker and Docker Compose on the target host
- A running Consul instance (`eclipse.slm.consul`)
- A running Prometheus instance reachable as `prometheus:9090` on the compose network (`eclipse.slm.monitoring`)
- The `INSTALL_DIRECTORY` environment variable set on the controller. Grafana configuration is written to `<INSTALL_DIRECTORY>/config/grafana`.

Install the external roles with:

    ansible-galaxy install -r roles/grafana/requirements.yml

Role Variables
--------------

The role has no defaults of its own. It asserts that these inputs are set:

| Variable                     | Description                                         |
|------------------------------|-----------------------------------------------------|
| `INSTALL_DIRECTORY` (env)    | Installation directory of SLM on the controller     |
| `ENV.COMPOSE_PROJECT_NAME`   | Name of the Docker Compose project                  |
| `_store_compose_dir`         | Directory where the compose files are stored        |
| `ENV.CONSUL.SCHEME.INTERNAL` | Scheme of the Consul instance                       |
| `ENV.CONSUL.HOST.INTERNAL`   | Host of the Consul instance                         |
| `ENV.CONSUL.PORT.INTERNAL`   | Port of the Consul instance                         |
| `_consul_token`              | Token used to register the service in Consul        |

The `ENV` structure is provided by the `eclipse.slm.env` role. Whether the installer runs this role is controlled by `ENV.GRAFANA.ENABLED` (default `true` in `eclipse.slm.env`).

**Note:** The Grafana admin password is set to `admin` in [tasks/main.yml](tasks/main.yml). Change it after the first login.

Dependencies
------------

From [requirements.yml](requirements.yml):

- [`eclipse-slm.grafana`](https://github.com/eclipse-slm/slm-ansible-role-grafana): deploys Grafana, Loki and Alloy
- [`eclipse-slm.consul_client`](https://github.com/eclipse-slm/slm-ansible-role-consul-client): registers the service in Consul

Roles from this collection that must run first: `eclipse.slm.env`, `eclipse.slm.consul` and `eclipse.slm.monitoring`.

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

A Molecule scenario is available in [molecule/default](molecule/default). It runs on KubeVirt by default (`MOLECULE_DRIVER: kubevirt`) and sets up env, Vault, Consul and monitoring before it runs this role:

    cd roles/grafana
    molecule test

License
-------

MIT-0
