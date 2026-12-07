# Redireccion HTTP de Apolo

GET http://apolo.olimpo.test/apolo.html
HTTP 302
Location: https://apolo.olimpo.test/apolo.html


# Redireccion HTTP de Atenea

GET http://atenea.olimpo.test/atenea.html
HTTP 302
Location: https://atenea.olimpo.test/atenea.html


# Acceso HTTPS a Apolo

GET https://apolo.olimpo.test/apolo.html
HTTP 200
[Asserts]
body contains "Apolo site"


# Acceso HTTPS a Atenea

GET https://atenea.olimpo.test/atenea.html
HTTP 200
[Asserts]
body contains "Atenea site"


# Restriccion por IP desde el host

GET https://apolo.olimpo.test/solo-ip/
HTTP 403


# Restriccion por dominio desde el host

GET https://apolo.olimpo.test/solo-dominio/
HTTP 200
[Asserts]
body contains "Acceso permitido"