# Publicación RC10

La rama r23/servidor-publico ejecuta las pruebas y exporta ambos candidatos. Se conserva RC9 hasta publicar los dos archivos verificados.

Si los tres secretos CW_ANDROID_KEYSTORE_B64, CW_ANDROID_KEY_ALIAS y CW_ANDROID_KEY_PASSWORD existen, se usa la clave original y se compara la firma con RC9. Si ninguno existe, el propietario autorizó una nueva clave RSA 3072 con contraseña aleatoria. Se valida el certificado del APK contra esa clave. Una configuración parcial bloquea la publicación.

La nueva clave y su contraseña permanecen en un directorio temporal del ejecutor y se borran al finalizar. Se crea un respaldo cifrado mediante CMS AES-256-GCM y RSA-OAEP SHA-256 usando únicamente el certificado público deploy/rc10-recovery-public.pem. El archivo RC10-firma-respaldo-cifrado.cms puede acompañar al release; no contiene secretos legibles. La clave privada de recuperación se entrega al propietario por separado, nunca al repositorio. El propietario debe guardarla fuera de GitHub.

Para recuperar: openssl cms -decrypt -binary -inform DER -in RC10-firma-respaldo-cifrado.cms -inkey recuperar-firma.pem -out firma.tar.gz. Después extraer el archivo en un directorio privado. Contiene colombwar.jks, password.txt y alias.txt. Para futuras versiones, configurar los tres secretos con la clave recuperada (keystore en base64) y comparar con el certificado de RC10, no RC9. No volver a generar una clave tras la publicación.

Si se usa la nueva firma, desinstalar RC9 una sola vez antes de instalar RC10. Las futuras actualizaciones deben conservar la clave RC10. No se modifica ni elimina la publicación RC9.

Pruebas físicas y despliegue autónomo del servidor siguen pendientes.
