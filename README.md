# Web Lab 4 - Apache Monitoring

**Author:** Jorge García

## Overview

This lab continues the configuration from Web Lab 3. Its purpose is to monitor Apache requests, active connections, resource usage, HTTP errors and access and error logs. It also introduces `apachetop` and the Apache `mod_status` module.

## Infrastructure

| Virtual machine | Hostname | IP address | Service |
| --- | --- | --- | --- |
| dns | ns1.olimpo.test | 192.168.57.10 | BIND9 DNS server |
| web | mercurio.olimpo.test | 192.168.57.11 | Apache HTTPS server |

Apolo and Atenea use HTTPS with a self-signed certificate. HTTP requests are redirected to HTTPS. The authentication and access restrictions from the previous labs are preserved.

## Start the lab

From the project directory, with Vagrant and VirtualBox installed:

```
vagrant up
vagrant status
vagrant ssh web
```

The provisioning scripts install `apachetop`, enable `mod_status`, configure the virtual hosts and generate the TLS certificate automatically.

## Check Apache status

Inside the web server:

```
sudo apache2ctl configtest
sudo apache2ctl -M | grep status
curl --cacert /etc/ssl/certs/olimpo.test.crt "https://apolo.olimpo.test/server-status?auto"
```

The status endpoint is restricted to local access. A request from the DNS machine returns HTTP 403.

## Documentation and tests

- [Lab documentation](doc/README.md): monitoring commands, configuration, results and screenshots.
- `tests/host.hurl` and `tests/dns.hurl`: regression tests inherited from Web Lab 3. The public TLS certificate used by the tests is generated in `tests/olimpo.test.crt` during provisioning. The private key remains on the web server.

