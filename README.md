# GestoPago Digital Commerce (Frontend Web & Flutter Móvil)

Plataforma empresarial de comercio digital y pagos de servicios integrada con los servicios REST del backend (`prueba`) y **GestoPago**.

## Características Principales

- **Aplicación Multiplataforma Responsiva (Web & Móvil):** Diseño adaptativo con `NavigationRail` en Web/Escritorio y `NavigationBar` en dispositivos móviles.
- **Clean Architecture & Provider:** Separación estricta en capas `Core`, `Domain`, `Data` y `Presentation`.
- **Módulo 1 - Autenticación y Exclusividad de Sesión Única:**
  - Inicio de sesión con Spring Security JWT (`POST /auth/login`) con enlace directo a `clienteId` y `usuarioId`.
  - Control de sesión única respaldado por el servidor (`POST /sesiones/activa`, `/sesiones/cerrar-remota`). Si un usuario con sesión abierta en Móvil inicia sesión en Web, la sesión anterior queda invalidada (`401 SESION_INVALIDA`) y la app bloquea el acceso mostrando una alerta de seguridad.
- **Módulo 2 - Autenticación Multifactor Dual (2FA OTP & Google Authenticator TOTP):**
  - Verificación obligatoria de segundo factor al iniciar sesión (`PropositoOtp.LOGIN`) y al autorizar cada compra (`PropositoOtp.PAGO_SERVICIO`).
  - Envío de código OTP de 6 dígitos por correo vía Brevo SMTP (compatible con **Outlook**, **Hotmail**, **Live**, **Gmail** y correos institucionales).
  - Soporte integrado para Google Authenticator TOTP RFC 6238 con llave Base32 (`totpSecret`) y enlace `otpAuthUri` para escaneo y generación de códigos temporales de 30 segundos.
- **Módulo 3 - Catálogo Oficial de Productos GestoPago:**
  - Consulta con caché en memoria, búsqueda reactiva, filtros por categoría con desplazamiento horizontal y vertical, paginación y modal de detalle.
- **Módulo 4 - Procesamiento de Compras con Idempotencia:**
  - Bloqueo contra doble clic, generación de `idempotencyKey` único por operación y custodia segura ante `TIMEOUT` (HTTP 504) con consulta de estado real (`POST /transacciones/consultar`) antes de reintentar.
- **Módulo 5 - Historial de Compras Exitosas:**
  - Consulta paginada y ordenada cronológicamente de operaciones `EXITOSA` (`POST /historial/consultar`) y comprobante detallado (`POST /historial/detalle`).
- **Validaciones Estrictas en Tiempo Real:**
  - Campos de nombres y apellidos: **solo letras y espacios** (bloquea números y símbolos), **mínimo 3 y máximo 52 caracteres**.
  - Campos numéricos (Teléfono 10 dígitos, LADA, CP 5 dígitos, No. Exterior/Interior, Cuenta 16 dígitos, OTP 6 dígitos): **exclusivamente números** (bloquea letras).
  - Validación de correo Outlook/Gmail, CURP (18 caracteres), RFC (13 caracteres), mayoría de edad (18+ años) y contraseña segura.

## Ejecución y Pruebas

```powershell
cd frontend/gestopago_front
flutter pub get
flutter analyze
flutter test
```

Para ejecutar en navegador Web (puerto 3000 autorizado en CORS del backend):
```powershell
flutter run -d chrome --web-port 3000
```

Consulta la documentación arquitectónica completa y el inventario de endpoints en [`docs/ARQUITECTURA_Y_ENDPOINTS_FRONTEND.md`](docs/ARQUITECTURA_Y_ENDPOINTS_FRONTEND.md).
