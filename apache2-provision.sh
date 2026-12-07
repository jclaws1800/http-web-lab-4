set -e

#
# Copiar ficheros de configuracion de Apache2
#

cp -v /vagrant/files/mercurio.olimpo.test/apache2.conf /etc/apache2/apache2.conf
cp -v /vagrant/files/mercurio.olimpo.test/apolo.olimpo.test.conf /etc/apache2/sites-available/
cp -v /vagrant/files/mercurio.olimpo.test/atenea.olimpo.test.conf /etc/apache2/sites-available/
cp -v /vagrant/files/mercurio.olimpo.test/apolo.olimpo.test.ssl.conf /etc/apache2/sites-available/
cp -v /vagrant/files/mercurio.olimpo.test/atenea.olimpo.test.ssl.conf /etc/apache2/sites-available/

#
# Configurar la autenticacion basica
#

a2enmod auth_basic authn_file authz_user authz_host

cp -v /vagrant/files/mercurio.olimpo.test/.htpasswd-apolo /etc/apache2/.htpasswd-apolo

chown root:www-data /etc/apache2/.htpasswd-apolo
chmod 640 /etc/apache2/.htpasswd-apolo

#
# Habilitar SSL
#

a2enmod ssl

#
# Habilitar el modulo de monitorizacion
#

a2enmod status

#
# Generar el certificado y la clave privada
#

if [ ! -s /etc/ssl/private/olimpo.key ] || [ ! -s /etc/ssl/certs/olimpo.test.crt ]; then
    openssl req -x509 -nodes -days 825 -newkey rsa:2048 \
        -keyout /etc/ssl/private/olimpo.key \
        -out /etc/ssl/certs/olimpo.test.crt \
        -config /vagrant/files/mercurio.olimpo.test/olimpo.cnf
fi

#
# Configurar los permisos
#

chown root:ssl-cert /etc/ssl/private/olimpo.key
chmod 640 /etc/ssl/private/olimpo.key
chown root:root /etc/ssl/certs/olimpo.test.crt
chmod 644 /etc/ssl/certs/olimpo.test.crt

#
# Habilitar los servidores virtuales
#

a2ensite apolo.olimpo.test.conf
a2ensite atenea.olimpo.test.conf
a2ensite apolo.olimpo.test.ssl.conf
a2ensite atenea.olimpo.test.ssl.conf

#
# Configurar el cortafuegos
#

ufw allow ssh
ufw allow 80/tcp
ufw allow 443/tcp
ufw --force enable

#
# Copiar el certificado publico para las pruebas
#

cp -v /etc/ssl/certs/olimpo.test.crt /vagrant/tests/olimpo.test.crt

#
# Comprobar la configuracion y reiniciar Apache
#

apache2ctl configtest
systemctl restart apache2