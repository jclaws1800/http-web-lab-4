# Web Lab 4 - Apache Monitoring

**Author:** Jorge García

## 1. Initial configuration

This lab starts from the DNS and Apache configuration of Web Lab 3. The aim is to monitor the web server without removing any of its previous functionality.

| Machine | Hostname | IP address |
| --- | --- | --- |
| dns | ns1.olimpo.test | 192.168.57.10 |
| web | mercurio.olimpo.test | 192.168.57.11 |

Both machines use Debian Bookworm, Vagrant and VirtualBox. The web server hosts `apolo.olimpo.test` and `atenea.olimpo.test`. Both sites redirect HTTP requests to HTTPS, and UFW allows SSH (22), HTTP (80) and HTTPS (443).

The virtual machines are started from PowerShell in the project directory:

```
vagrant up
vagrant status
vagrant ssh web
```

The initial configuration can be checked inside `web` with:

```
dig apolo.olimpo.test A +short
dig atenea.olimpo.test A +short
sudo apache2ctl configtest
sudo apache2ctl -S
sudo ufw status
curl -i --cacert /etc/ssl/certs/olimpo.test.crt https://apolo.olimpo.test/apolo.html
curl -i --cacert /etc/ssl/certs/olimpo.test.crt https://atenea.olimpo.test/atenea.html
```

The tests in this lab use HTTPS instead of plain HTTP because of the redirects configured in the previous lab. The self-signed certificate is supplied to `curl` with `--cacert` to verify the TLS connection.

## 2. Key monitoring metrics

### 2.1. Request performance

The access log records the requests handled by Apache. Requests were made to an existing page, a missing page and a protected directory to generate different HTTP status codes.

From `web`:

```
curl -i --cacert /etc/ssl/certs/olimpo.test.crt https://apolo.olimpo.test/apolo.html
curl -i --cacert /etc/ssl/certs/olimpo.test.crt https://apolo.olimpo.test/index.html
curl -i --cacert /etc/ssl/certs/olimpo.test.crt https://apolo.olimpo.test/privado/
```

The expected codes are 200 (OK), 404 (Not Found) and 401 (Unauthorized).

The following command counts the HTTP status codes in Apolo's combined access log:

```
sudo awk '{print $9}' /var/log/apache2/apolo.olimpo.test.access.log | sort | uniq -c | sort -nr | head -10
```

- `awk '{print $9}'`: extracts the status code (the ninth field in this log format).
- `sort`: groups equal values together.
- `uniq -c`: counts each repeated value.
- `sort -nr`: sorts the counts in descending numerical order.
- `head -10`: displays the ten most frequent results.

The screenshot shows two 401 responses, two 200 responses and one 404 response. These are counts of recorded requests, not requests per second (RPS). The actual RPS metric can be consulted using `apachetop` or `mod_status`.

![HTTP status code counts](img/1-rendimiento-solicitudes.png)

### 2.2. Response time

Response time indicates how long a server takes to process a request. Increasing response times may be related to resource saturation, slow backend services or inefficient applications. The status module is used later in section 4 to consult server statistics, including request processing metrics.

### 2.3. Active connections

The following commands count established TCP connections involving ports 80 and 443:

```
ss -tan state established '( sport = :80 or dport = :80 )' | tail -n +2 | wc -l
ss -tan state established '( sport = :443 or dport = :443 )' | tail -n +2 | wc -l
```

- `ss`: displays socket information.
- `-t`: selects TCP sockets.
- `-a`: displays sockets regardless of their listening state.
- `-n`: displays numeric addresses and ports.
- `state established`: selects established connections.
- `sport` and `dport`: filter source or destination ports.
- `tail -n +2`: removes the header.
- `wc -l`: counts the remaining lines.

Both commands returned 0 at the time of the check. This is normal when there are no established connections at that instant. The second command was added because the websites use HTTPS.

![Active HTTP and HTTPS connections](img/2-conexiones-activas.png)

### 2.4. CPU and memory usage

The `top` command can monitor the processes running as the Apache service user:

```
top -u www-data
```

The main fields are `PID` (process ID), `USER`, `%CPU`, `%MEM` and `COMMAND`. In the screenshot, two `apache2` processes use 0.0% CPU and 2.2% memory each at that moment. The result is a snapshot rather than a load test.

Press `q` to exit `top`.

![Apache CPU and memory usage](img/3-cpu-memoria-apache.png)

### 2.5. HTTP errors

HTTP 4xx responses indicate client-side errors, such as a missing resource or denied access. HTTP 5xx responses indicate server-side errors.

To count matching entries in the access log:

```
sudo grep " 5[0-9][0-9] " /var/log/apache2/apolo.olimpo.test.access.log | wc -l
sudo grep " 4[0-9][0-9] " /var/log/apache2/apolo.olimpo.test.access.log | wc -l
```

The expressions match three-digit codes starting with 5 or 4 between spaces. The captured results show zero 5xx entries and three 4xx entries. The latter are expected because the test requests include missing and protected resources.

These commands count matching log lines; to calculate an error rate as a percentage, the number of errors must be divided by the total number of requests over the same period.

![HTTP error counts](img/4-tasas-de-error.png)

### 2.6. Real-time monitoring with apachetop

`apachetop` reads the Apache access log and displays statistics about request activity, transfer volume, request frequency and HTTP status categories.

Install and run it inside `web`:

```
sudo apt install -y apachetop
sudo apachetop -f /var/log/apache2/apolo.olimpo.test.access.log
```

While `apachetop` is running, open a second terminal and connect to the DNS machine:

```
vagrant ssh dns
```

Generate traffic from `dns`:

```
curl -i --cacert /vagrant/tests/olimpo.test.crt https://apolo.olimpo.test/apolo.html
curl -i --cacert /vagrant/tests/olimpo.test.crt https://apolo.olimpo.test/index.html
curl -i --cacert /vagrant/tests/olimpo.test.crt https://apolo.olimpo.test/privado/
```

The screenshot shows three requests: one 2xx response (33.3%), two 4xx responses (66.7%) and no 5xx responses. The recent activity window shows no new requests at the instant of the capture. The requests were deliberately generated to check the monitor.

Press `q` to exit `apachetop`.

![Real-time monitoring with apachetop](img/5-monitorizacion-apachetop.png)

## 3. Monitoring Apache logs

Apache uses separate access and error logs for each virtual host. Apolo's logs are located at:

```
/var/log/apache2/apolo.olimpo.test.access.log
/var/log/apache2/apolo.olimpo.test.error.log
```

The access log records HTTP requests and responses. The error log records server errors, configuration problems and access denials.

### 3.1. Access log in real time

From `web`:

```
sudo tail -f /var/log/apache2/apolo.olimpo.test.access.log
```

The `-f` option follows the file and displays new entries as requests arrive. From `dns`, request Apolo's page:

```
curl -i --cacert /vagrant/tests/olimpo.test.crt https://apolo.olimpo.test/apolo.html
```

The screenshot shows requests from `192.168.57.10` with response codes 200, 404 and 401, including a new successful request to `/apolo.html`.

![Access log monitoring](img/6-monitorizacion-access-log.png)

Press `Ctrl + C` to stop following the log.

### 3.2. Error log in real time

From `web`:

```
sudo tail -f /var/log/apache2/apolo.olimpo.test.error.log
```

From `dns`, request the directory restricted by domain:

```
curl -i --cacert /vagrant/tests/olimpo.test.crt https://apolo.olimpo.test/solo-dominio/
```

The DNS machine receives HTTP 403 Forbidden because of the domain restriction configured in Web Lab 2. The Apache error log records `AH01630: client denied by server configuration` for the request from `192.168.57.10`.

![Error log and denied request](img/7-monitorizacion-error-log.png)

Press `Ctrl + C` to exit.

### 3.3. Searching for errors and bot traffic with grep

Specific entries can be located with `grep`:

```
sudo grep " 5[0-9][0-9] " /var/log/apache2/apolo.olimpo.test.access.log
sudo grep " 4[0-9][0-9] " /var/log/apache2/apolo.olimpo.test.access.log
sudo grep -i "bot" /var/log/apache2/apolo.olimpo.test.access.log
```

The first two commands look for server and client error responses. The `-i` option makes the bot search case-insensitive. It searches for text matching `bot` and does not prove that the request came from an actual automated client.

A controlled test was performed from `web` using a custom User-Agent:

```
curl -A "TestBot" --cacert /vagrant/tests/olimpo.test.crt https://apolo.olimpo.test/apolo.html
sudo grep -i "bot" /var/log/apache2/apolo.olimpo.test.access.log
```

The result shows a successful HTTP 200 request from `192.168.57.11` with the User-Agent `TestBot`. It is simulated traffic used to verify the filter.

![Filtering requests with grep](img/8-filtrado-registros-grep.png)

## 4. Apache status module

### 4.1. Enable mod_status

From the web server:

```
sudo a2enmod status
sudo apache2ctl -M | grep status
```

The module was already enabled. The output `status_module (shared)` confirms that it is loaded.

### 4.2. Configure the status endpoint

The following block was added to `files/mercurio.olimpo.test/apolo.olimpo.test.ssl.conf`, inside the existing HTTPS virtual host and before its closing `</VirtualHost>` tag:

```
<Location "/server-status">
    SetHandler server-status
    Require local
</Location>
```

- `Location`: applies the configuration to the `/server-status` URL.
- `SetHandler server-status`: makes the status module handle requests to that URL.
- `Require local`: restricts access to the local machine.

The block is configured in the SSL virtual host instead of the HTTP virtual host because the HTTP site redirects traffic to HTTPS. The previous authentication, directory restrictions and error documents are preserved.

Copy the modified configuration to Apache, check its syntax and restart the service:

```
sudo cp /vagrant/files/mercurio.olimpo.test/apolo.olimpo.test.ssl.conf /etc/apache2/sites-available/
sudo apache2ctl configtest
sudo systemctl restart apache2
```

The screenshot confirms that the module is loaded and the configuration returns `Syntax OK`.

![Status module configuration](img/9-configuracion-mod-status.png)

### 4.3. Access Apache statistics

From `web`:

```
curl -i --cacert /etc/ssl/certs/olimpo.test.crt "https://apolo.olimpo.test/server-status?auto"
```

The `?auto` parameter returns a machine-readable plain-text status report. The captured response is HTTP 200 OK with content type `text/plain`.

Important fields that can be inspected in the full report include:

| Field | Meaning |
| --- | --- |
| Total Accesses | Total requests recorded by the status module |
| Total kBytes | Total data transferred, in kilobytes |
| Uptime | Time the server has been running, in seconds |
| ReqPerSec | Average requests per second |
| DurationPerReq | Average request processing duration, in milliseconds |
| BusyWorkers | Workers currently processing requests |
| IdleWorkers | Workers available to process requests |
| Scoreboard | Current state of Apache workers |

The status report allows request performance and processing times to be monitored. The recorded screenshot shows the successful HTTP response, but does not show the full report or the numerical values of these fields.

![Successful local server-status request](img/10-estadisticas-apache.png)

To display selected metrics directly, the following optional command can be used inside `web`:

```
curl -s --cacert /etc/ssl/certs/olimpo.test.crt "https://apolo.olimpo.test/server-status?auto" | grep -E '^(Total Accesses|Total kBytes|Uptime|ReqPerSec|DurationPerReq|BusyWorkers|IdleWorkers|Scoreboard):'
```

### 4.4. Verify the access restriction

From `dns`:

```
curl -i --cacert /vagrant/tests/olimpo.test.crt "https://apolo.olimpo.test/server-status?auto"
```

The screenshot confirms HTTP 403 Forbidden, so the status page is not accessible from the DNS machine. This protects internal server information from remote clients.

![Remote access to server-status denied](img/11-restriccion-server-status.png)

## 5. Automatic provisioning

The monitoring configuration is stored in the repository so it can be reproduced without manual setup.

### 5.1. Vagrantfile

The Apache package installation provisioner now includes `apachetop`:

```
mercurio.vm.provision "shell", name: "apache2",
                      inline: "apt-get install -y apache2 curl ufw openssl ssl-cert apachetop"
```

The DNS configuration and synced web directories are unchanged.

### 5.2. apache2-provision.sh

The status module is enabled immediately after SSL:

```
# Habilitar SSL
a2enmod ssl

# Habilitar el modulo de monitorizacion
a2enmod status
```

The existing provisioning script already copies the updated SSL virtual host:

```
cp -v /vagrant/files/mercurio.olimpo.test/apolo.olimpo.test.ssl.conf /etc/apache2/sites-available/
```

It also preserves authentication, certificate generation and permissions, virtual host activation, UFW rules and the public certificate used for testing. Finally, it validates and restarts Apache:

```
apache2ctl configtest
systemctl restart apache2
```

From PowerShell, apply the configuration:

```
vagrant validate
vagrant provision web
vagrant ssh web
```

Then, inside `web`:

```
dpkg -l apachetop
sudo apache2ctl -M | grep status
sudo apache2ctl configtest
curl -i --cacert /etc/ssl/certs/olimpo.test.crt "https://apolo.olimpo.test/server-status?auto"
```

The screenshot confirms that `apachetop` 0.23.2-1 is installed, the status module is loaded, the syntax is valid and the local status request returns HTTP 200.

![Automatic installation and monitoring configuration](img/12-automatizacion-monitorizacion.png)

## 6. Final reconstruction and verification

To check that the lab can be reproduced from the repository, the virtual machines were destroyed and recreated. From PowerShell in the project directory:

```
vagrant destroy -f
Remove-Item tests/olimpo.test.crt
vagrant up
vagrant status
```

The generated public certificate is ignored by Git and is copied into the shared tests directory by provisioning. The private key is generated inside the web machine and is not included in the repository.

From `web`, after reconstruction:

```
sudo apache2ctl configtest
sudo apache2ctl -M | grep status
sudo ufw status
dpkg -l apachetop
curl -i --cacert /etc/ssl/certs/olimpo.test.crt "https://apolo.olimpo.test/server-status?auto"
```

The final screenshot shows `Syntax OK`, the loaded status module, an active firewall allowing ports 22, 80 and 443, the installed `apachetop` package and HTTP 200 for the local status request.

![Final verification after reconstruction](img/13-reconstruccion-final.png)

From `dns`, repeat the remote request:

```
curl -i --cacert /vagrant/tests/olimpo.test.crt "https://apolo.olimpo.test/server-status?auto"
```

The final restriction check still returns HTTP 403 Forbidden.

![Final remote access restriction](img/14-restriccion-final.png)

### 6.1. Regression tests from Web Lab 3

The existing Hurl tests remain in the project to check HTTPS, redirects, Basic Authentication and the IP and domain restrictions. They are additional to the monitoring exercises in this lab.

From Windows, in the project directory:

```
hurl --test --cacert tests/olimpo.test.crt --resolve apolo.olimpo.test:80:192.168.57.11 --resolve apolo.olimpo.test:443:192.168.57.11 --resolve atenea.olimpo.test:80:192.168.57.11 --resolve atenea.olimpo.test:443:192.168.57.11 tests/host.hurl
```

This file contains six requests. The expected result is six successful requests.

From PowerShell, connect to the DNS machine:

```
vagrant ssh dns
```

Inside `dns`, enter the password of the lab user `alumno` interactively:

```
cd /vagrant/tests
read -rsp "Password: " HURL_VARIABLE_password
echo
export HURL_VARIABLE_password
hurl --test --cacert olimpo.test.crt dns.hurl
unset HURL_VARIABLE_password
exit
```

This file contains five requests. The expected result is five successful requests. The password is not stored in the README or passed in plain text on the command line. The final screenshots provided for this lab cover the monitoring checks, not the Hurl regression results.

## 7. Conclusion

The lab demonstrates how to monitor Apache using socket and process information, HTTP status codes, real-time log monitoring, `apachetop` and `mod_status`. The monitoring configuration is included in the automated Vagrant provisioning, and the final captures confirm that the status endpoint remains available locally and restricted from the DNS machine after reconstruction.

## References

- Web Lab 4 - Pruebas de monitorización (class guide).
- [Apache HTTP Server - mod_status](https://httpd.apache.org/docs/2.4/mod/mod_status.html)
- [Apache monitoring tools](https://last9.io/blog/apache-monitoring-tools/)
