# Acceso sin credenciales

GET https://apolo.olimpo.test/privado/
HTTP 401


# Acceso con credenciales correctas

GET https://apolo.olimpo.test/privado/
[BasicAuth]
alumno: {{password}}
HTTP 200
[Asserts]
body contains "Contenido privado de Apolo"


# Acceso con credenciales incorrectas

GET https://apolo.olimpo.test/privado/
[BasicAuth]
alumno: incorrecta-hurl-123
HTTP 401


# Restriccion por IP desde DNS

GET https://apolo.olimpo.test/solo-ip/
HTTP 200
[Asserts]
body contains "Acceso permitido desde esta IP"


# Restriccion por dominio desde DNS

GET https://apolo.olimpo.test/solo-dominio/
HTTP 403