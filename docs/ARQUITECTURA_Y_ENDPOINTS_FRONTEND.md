# Documentación Técnica de Arquitectura, Seguridad e Inventario de Endpoints REST (Frontend Web & Flutter)

## 1. Arquitectura de Software (Clean Architecture Multiplataforma)

La aplicación `gestopago_front` está diseñada bajo **Clean Architecture** con separación estricta de responsabilidades para operar de manera unificada y responsiva tanto en **Web** (navegadores de escritorio, tablet y móvil) como en **Dispositivos Móviles** (Android / iOS / Windows).

```
lib/
├── core/
│   ├── config/              # AppConfig: variables de entorno (--dart-define) y cambio de URL en caliente
│   ├── error/               # Excepciones tipadas (AppException) y Failures de dominio
│   ├── network/             # ApiEndpoints y DioClient con interceptores JWT y detector de sesión única
│   ├── security/            # SecureStorageService (flutter_secure_storage cifrado, cero contraseñas en plano)
│   ├── theme/               # AppTheme: sistema de diseño empresarial Fintech
│   └── validators/          # InputValidators e InputFormatters en tiempo real (letras vs números, 3-52, Outlook/Gmail)
├── domain/
│   ├── entities/            # Entidades inmutables de negocio (UserAuth, ActiveSession, OtpChallenge, Product, PagoResult, Historial)
│   ├── repositories/        # Contratos abstractos de repositorios
│   └── usecases/            # Casos de uso (Login, Verify2faOtp, ManageActiveSession, RegisterClient, GetCatalog, ProcessPurchase, History)
├── data/
│   └── repositories/        # Implementaciones de repositorios con caché en memoria, deduplicación HTTP y serialización JSON
└── presentation/
    ├── providers/           # Administración formal del estado reactivo con Provider / ChangeNotifier
    ├── screens/             # Pantallas responsivas (Login, OTP 2FA, Registro Cliente, Catálogo, Compras, Historial, Sesión Única)
    └── widgets/             # Componentes reutilizables (ProductLogoBadge, ServerConfigDialog)
```

---

## 2. Justificación Técnica: ¿Por qué el Segundo Factor (2FA) NO debe validarse únicamente en el Frontend?

Validar el segundo factor de autenticación (OTP) únicamente en el frontend constituiría una **vulnerabilidad crítica de seguridad (Client-Side Trust / CWE-602)** por las siguientes razones:

1. **Inspección de Tráfico y Memoria del Cliente:** Si el servidor enviara el código OTP real al cliente para que el frontend lo comparara con lo que escribe el usuario, cualquier atacante con herramientas de desarrollo del navegador (DevTools Network tab) o un proxy interceptor (Burp Suite, OWASP ZAP) vería el código en la respuesta JSON sin necesidad de tener acceso al correo electrónico de la víctima.
2. **Manipulación del Estado Local (Bypass de UI):** En aplicaciones Web o móviles, un atacante puede modificar variables en memoria o alterar el código JavaScript/binario para forzar `is2faVerified = true` si el servidor no exige una prueba criptográfica verificada en backend.
3. **Control de Intentos Fallidos y Anti-Fuerza Bruta:** Un control de intentos en frontend se reinicia simplemente recargando la página o borrando el almacenamiento local. En nuestra arquitectura, el backend (`POST /otp/validar`) lleva el conteo en PostgreSQL (`intentos_fallidos` vs `max_intentos = 3`) y bloquea irreversiblemente el desafío (`EstadoOtp.BLOQUEADO`, HTTP 423) al tercer intento fallido.
4. **Comparación Criptográfica en Tiempo Constante y Consumo Irreversible:** El servidor almacena únicamente el hash **HMAC-SHA-256** del código OTP, lo compara con `MessageDigest.isEqual` en tiempo constante para evitar *timing attacks*, marca el código como `CONSUMIDO` (impidiendo su reutilización) y emite un `authorizationToken` cifrado con **AES-256-GCM** vinculado al `usuarioId` y al `idempotencyKey` de la compra.

---

## 3. Decisiones de Seguridad Informática Implementadas

### 3.1. Seguridad para Flutter Móvil y Web
- **Almacenamiento Cifrado (`flutter_secure_storage`):** El token JWT y los metadatos de sesión se almacenan utilizando `AndroidOptions(encryptedSharedPreferences: true)` (Keystore en Android, Keychain en iOS, WebCrypto en Web). **Jamás se almacenan contraseñas, PINs ni códigos OTP en texto plano.**
- **Redacción de Datos Sensibles en Logs:** El interceptor de `DioClient` (`_logSanitizedRequest`) enmascara automáticamente los campos `password`, `pin`, `codigo`, `idToken`, `code` y `otpAuthToken` con `***REDACTED***` antes de cualquier impresión en modo debug.
- **Control de Acceso a Rutas Protegidas (`AuthGate`):** Ningún usuario puede navegar al catálogo, módulo de compras o historial si no cumple simultáneamente: 1) Token JWT activo en servidor y 2) Verificación 2FA completada (`AuthStatus.authenticated`).
- **Prevención de XSS e Inyección:** Todos los campos aplican `TextInputFormatter` que bloquean etiquetas HTML/JS (`<`, `>`, `script`, `javascript:`) antes de procesarse o enviarse al servidor.
- **Protección CSRF y CORS:** La comunicación es 100% *stateless* mediante encabezados `Authorization: Bearer <jwt>` (sin depender de cookies de sesión vulnerables a CSRF) y cumple con las políticas CORS estrictas del backend (`X-Platform`, `X-Device-Id`, `X-Idempotency-Key`).

### 3.2. Matriz de Validaciones Estrictas en Formularios
| Campo | Tipo de Entrada | Regla de Validación Estricta |
| :--- | :--- | :--- |
| `nombre`, `apellidoPaterno`, `apellidoMaterno` | Solo letras y espacios | Bloquea números y símbolos en teclado. Longitud obligatoria: **mínimo 3 y máximo 52 caracteres** (`^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]{3,52}$`). |
| `segundoNombre` | Solo letras y espacios | Opcional. Si se captura, bloquea números/símbolos y exige entre **3 y 52 caracteres**. |
| `correo` | Email sin espacios | Formato RFC válido compatible con **Outlook** (`@outlook.com`, `@outlook.es`, `@hotmail.com`, `@live.com`), **Gmail** (`@gmail.com`) y dominios institucionales. Máx. 100 caracteres. |
| `numeroTelefono`, `numeroTelefono2` | Puros números | `FilteringTextInputFormatter.digitsOnly`. Exactamente **10 dígitos numéricos** (`1000000000` a `9999999999`). |
| `lada` | Puros números | Exclusivamente dígitos numéricos entre **1 y 999** (1 a 3 dígitos). |
| `cp` (Código Postal) | Puros números | Exclusivamente **5 dígitos numéricos** (`01000` a `99999`). |
| `noExterior`, `noInterior` | Puros números | Exclusivamente enteros positivos (`1` a `32767`). |
| `curp` | Alfanumérico Mayúsculas | Exactamente **18 caracteres** con estructura oficial (`^[A-Z]{4}\d{6}[HM][A-Z]{5}\d{2}$`). |
| `rfc` | Alfanumérico Mayúsculas | Exactamente **13 caracteres** para Persona Física (`^[A-Z]{4}\d{6}[A-Z0-9]{3}$`). |
| `fechaNacimiento` | Fecha pasada | Valida que no sea fecha futura y que el titular tenga **18 años cumplidos o más**. |
| `password` (Registro) | Contraseña segura | Mínimo 8 caracteres, al menos 1 mayúscula, 1 minúscula, 1 número y 1 símbolo (`@$!%*?&`). |
| `numeroCuenta` | Puros números | Exactamente **16 dígitos numéricos** (`^\d{16}$`). |
| `codigo` (OTP 2FA) | Puros números | Exactamente **6 dígitos numéricos** (`^\d{6}$`). |
| `referencia` (Pago GestoPago) | Dinámico según producto | Si `tipoReferencia == 't'`: **10 dígitos numéricos**; si `'n'`: **4 a 40 dígitos numéricos**; si `'a'`: **4 a 100 alfanuméricos**. |

---

## 4. Inventario Completo de Servicios REST Consumidos

Todos los servicios responden con el envoltorio estándar `ApiResponse<T>`:
```json
{
  "code": "200",
  "message": "Operación exitosa",
  "timestamp": "2026-11-24T18:30:00",
  "data": { ... }
}
```

### 4.1. Iniciar Sesión Tradicional (Spring Security JWT)
- **Nombre del servicio:** Autenticación de usuario con credenciales y registro de sesión única en Spring Security.
- **URL:** `POST /auth/login`
- **Método HTTP:** `POST`
- **Parámetros:** Ninguno en URL (todo en `@RequestBody`).
- **Headers:** `Content-Type: application/json`, `X-Platform: FLUTTER_WEB | FLUTTER_MOBILE`, `X-Device-Id: <uuid>`
- **Requisitos de autenticación:** Público.
- **Estructura JSON de entrada:**
  ```json
  {
    "correo": "usuario@outlook.com",
    "password": "Password123!"
  }
  ```
- **Estructura JSON de respuesta (`data`):**
  ```json
  {
    "token": "eyJhbGciOiJIUzI1NiJ9...",
    "tipo": "Bearer",
    "usuarioId": 1,
    "clienteId": 1,
    "correo": "usuario@outlook.com",
    "nombre": "Juan Pérez"
  }
  ```
- **Códigos HTTP:** `200 OK`, `400 Bad Request` (`VALIDATION_ERROR`), `401 Unauthorized` (`CREDENCIALES_INVALIDAS`), `403 Forbidden` (`USUARIO_ERROR`, `CLIENTE_INACTIVO`, `LOGIN_BLOQUEADO`).

### 4.2. Autenticación Multifactor Dual (Brevo SMTP & Google Authenticator TOTP)
- **Nombre del servicio:** Generación de desafío 2FA con entrega de correo mediante Brevo SMTP y soporte simultáneo para TOTP RFC 6238 (Google Authenticator).
- **URL:** `POST /otp/generar`
- **Método HTTP:** `POST`
- **Headers:** `Authorization: Bearer <jwt>`, `Content-Type: application/json`
- **Requisitos de autenticación:** Requiere JWT activo.
- **Estructura JSON de entrada:**
  ```json
  {
    "proposito": "LOGIN",
    "operacionId": "tx-gp-uuid-opcional",
    "monto": 150.00
  }
  ```
- **Estructura JSON de respuesta (`data`):**
  ```json
  {
    "desafioId": "b89e7a2b-6c41-4c6e-8271-9c86a345de82",
    "proposito": "LOGIN",
    "operacionId": null,
    "expiraEnSegundos": 300,
    "maxIntentos": 3,
    "codigoSimulado": "492810",
    "correoDestino": "u*****o@outlook.com",
    "proveedorCorreo": "BREVO",
    "enviadoPorCorreo": true,
    "totpSecret": "JBSWY3DPEHPK3PXP",
    "otpAuthUri": "otpauth://totp/GestoPago:usuario@outlook.com?secret=JBSWY3DPEHPK3PXP&issuer=GestoPago",
    "mensaje": "Desafío OTP generado exitosamente. Vigencia de 5 minutos."
  }
  ```
- **Canales de Validación:** El backend valida el código ingresado tanto por HMAC-SHA-256 enviado por correo Brevo como por la ventana TOTP RFC 6238 de Google Authenticator.

### 4.4. Validación y Consumo de Código OTP (2FA)
- **Nombre del servicio:** Validación criptográfica HMAC-SHA-256 de OTP y emisión de token de autorización de operación.
- **URL:** `POST /otp/validar`
- **Método HTTP:** `POST`
- **Headers:** `Authorization: Bearer <jwt>`, `Content-Type: application/json`
- **Requisitos de autenticación:** Requiere JWT activo y titularidad del desafío (Anti-IDOR).
- **Estructura JSON de entrada:**
  ```json
  {
    "desafioId": "b89e7a2b-6c41-4c6e-8271-9c86a345de82",
    "codigo": "492810",
    "operacionId": "tx-gp-uuid-opcional"
  }
  ```
- **Estructura JSON de respuesta (`data`):**
  ```json
  {
    "desafioId": "b89e7a2b-6c41-4c6e-8271-9c86a345de82",
    "valido": true,
    "proposito": "PAGO_SERVICIO",
    "operacionId": "tx-gp-uuid",
    "authorizationToken": "token-aes-256-gcm-sellado",
    "mensaje": "Código de autenticación validado y consumido exitosamente"
  }
  ```
- **Códigos HTTP:** `200 OK`, `401 Unauthorized` (`OTP_INCORRECTO`), `403 Forbidden` (`OTP_NO_AUTORIZADO`), `404 Not Found` (`OTP_NO_ENCONTRADO`), `409 Conflict` (`OTP_YA_CONSUMIDO`), `410 Gone` (`OTP_EXPIRADO`), `423 Locked` (`OTP_BLOQUEADO`).

### 4.5. Administración de Sesiones Únicas
- **Nombre del servicio:** Consulta de sesión única activa y cierre voluntario o remoto.
- **URLs:**
  - `POST /sesiones/activa` (consulta estado de la sesión actual)
  - `POST /sesiones/cerrar` y `POST /auth/logout` (cierra sesión actual)
  - `POST /sesiones/cerrar-remota` (invalida una sesión específica por `sessionId`)
- **Método HTTP:** `POST`
- **Headers:** `Authorization: Bearer <jwt>`, `Content-Type: application/json`
- **Estructura JSON de entrada (`/sesiones/cerrar-remota`):**
  ```json
  {
    "sessionId": "a1b2c3d4-e5f6-7890-abcd-ef1234567890",
    "motivo": "Cierre remoto solicitado por el usuario"
  }
  ```
- **Estructura JSON de respuesta (`data`):** `SesionResponse` (`sessionId`, `usuarioId`, `correo`, `plataforma`, `deviceInfo`, `ipOrigen`, `estado`, `fechaCreacion`, `fechaExpiracion`, `ultimaActividad`, `fechaCierre`).
- **Códigos HTTP:** `200 OK`, `401 Unauthorized` (`SESION_INVALIDA`), `403 Forbidden` (`SESION_NO_AUTORIZADA`), `404 Not Found` (`SESION_NO_ENCONTRADA`).

### 4.6. Catálogo Oficial de Productos GestoPago
- **Nombre del servicio:** Consulta del catálogo sincronizado desde GestoPago (`getProductList.do`) en caché MongoDB.
- **URL:** `POST /catalogo/productos` (con respaldo en `POST /gestopago/catalogo`)
- **Método HTTP:** `POST`
- **Headers:** `Authorization: Bearer <jwt>`, `Content-Type: application/json`
- **Estructura JSON de entrada:** `{}`
- **Estructura JSON de respuesta (`data`):**
  ```json
  {
    "total": 903,
    "fechaActualizacion": "2026-11-24T10:30:00",
    "productos": [
      {
        "idproducto": 201,
        "producto": "Paquete Amigo 100",
        "servicio": "Telcel",
        "precio": 100.00,
        "idservicio": 105,
        "idcattiposervicio": 1,
        "tipofront": 1,
        "tiporeferencia": "t",
        "legend": "Recarga electrónica instantánea",
        "hasdigitoverificador": false,
        "showayuda": false,
        "upc": "750100201",
        "activo": true,
        "logourl": "https://gestopago.portalventas.net/logos/105.png"
      }
    ]
  }
  ```
- **Códigos HTTP:** `200 OK`, `401 Unauthorized`, `502/503` (`CATALOGO_NO_DISPONIBLE`).

### 4.7. Procesamiento de Compra / Pago GestoPago
- **Nombre del servicio:** Débito financiero en dos fases con firma AES-256/CBC ante `sendTx.do` de GestoPago.
- **URL:** `POST /transacciones/pagar`
- **Método HTTP:** `POST`
- **Headers:** `Authorization: Bearer <jwt>`, `Content-Type: application/json`, `X-Idempotency-Key: <uuid>`
- **Estructura JSON de entrada:**
  ```json
  {
    "numeroCuenta": "4444000000000101",
    "idServicio": 105,
    "idProducto": 201,
    "monto": 100.00,
    "idDistribuidor": 83,
    "referencia": "5512345678",
    "bandera": "T",
    "pin": "Seguridad2026!",
    "upc": "750100201",
    "idempotencyKey": "tx-gp-c56a4180-65aa-42ec-a945-5fd21dec0538",
    "otpAuthToken": "token-aes-256-gcm-emitido-por-otp-validar",
    "otpDesafioId": "b89e7a2b-6c41-4c6e-8271-9c86a345de82"
  }
  ```
- **Estructura JSON de respuesta (`data`) y Formato de Recibo / Comprobante Oficial:**
  ```json
  {
    "tituloRecibo": "PAGO RECHAZADO",
    "folio": "d2199133-5b22-4695-8d36-fcba42f044be",
    "numeroCuenta": "1234567890128591",
    "cuentaCargoEnmascarada": "************8591",
    "monto": 200.00,
    "moneda": "MXN",
    "estado": "RECHAZADA",
    "nombreServicio": "ABIB",
    "nombreProducto": "ABIB 200",
    "logoUrl": "/gestopago/logo/2284",
    "referencia": "1111111111",
    "upc": "7501430289",
    "autorizacion": "-1",
    "codigoRespuestaProveedor": "-1",
    "respuestaProveedor": "Servicio no disponible a causa de origen no válido",
    "mensajeProveedor": "Servicio no disponible a causa de origen no válido",
    "fechaEnvio": "2026-11-24T19:33:58",
    "fecha": "2026-11-25T01:33:00"
  }
  ```
- **Códigos HTTP y Manejo Especial de Rechazo (`422`):**
  - `200 OK`: Compra `EXITOSA`. Abre el comprobante verde de pago exitoso.
  - `400 Bad Request`: Error de formato (`VALIDATION_ERROR`, mostrando el mapa de errores `{ campo: mensaje }`).
  - `401 Unauthorized`: `PIN_INVALIDO`, `OTP_REQUERIDO`, `OTP_NO_AUTORIZADO` o `SESION_INVALIDA`.
  - `403 Forbidden`: Protección Anti-IDOR o cuenta bloqueada (`CUENTA_BLOQUEADA_PIN`).
  - `409 Conflict`: `TRANSACCION_EN_PROCESO`, `IDEMPOTENCIA_CONFLICTO_DATOS` o `TRANSACCION_REVERTIDA`.
  - `422 Unprocessable Entity`: `TRANSACCION_RECHAZADA`. **Manejo especial:** El backend devuelve en `data` el comprobante de rechazo con `autorizacion: "-1"`, `codigoRespuestaProveedor: "-1"` y saldo restituido. El frontend extrae el recibo y muestra directamente el modal de Recibo de Pago Rechazado sin tratarlo como error genérico.
  - `504 Gateway Timeout`: `TIMEOUT` (transacción puesta en custodia; no se debe generar un cobro nuevo sin consultar primero `/transacciones/consultar`).

### 4.8. Consulta de Estado Real de Transacción (Conciliación / Timeout)
- **Nombre del servicio:** Verificación de estado por folio UUID o clave de idempotencia.
- **URL:** `POST /transacciones/consultar`
- **Método HTTP:** `POST`
- **Headers:** `Authorization: Bearer <jwt>`, `Content-Type: application/json`
- **Estructura JSON de entrada:** `{"folio": "tx-gp-c56a4180-65aa-42ec-a945-5fd21dec0538"}`
- **Estructura JSON de respuesta (`data`):** `PagoResponse` / `ComprobanteRecibo`.
- **Códigos HTTP:** `200 OK`, `403 Forbidden` (Anti-IDOR), `404 Not Found`.

### 4.9. Historial Paginado de Compras y Detalle
- **Nombre del servicio:** Historial de operaciones del usuario autenticado y consulta de detalle de recibo.
- **URLs:** `POST /historial/consultar` y `POST /historial/detalle`
- **Método HTTP:** `POST`
- **Headers:** `Authorization: Bearer <jwt>`, `Content-Type: application/json`
- **Estructura JSON de entrada (`/historial/consultar`):**
  ```json
  {
    "estado": "EXITOSA",
    "numeroCuenta": "4444000000000101",
    "idServicio": 105,
    "fechaInicio": "2026-11-01T00:00:00",
    "fechaFin": "2026-11-25T23:59:59",
    "pagina": 0,
    "elementosPorPagina": 10
  }
  ```
- **Estructura JSON de entrada (`/historial/detalle`):** `{"folio": "d2199133-5b22-4695-8d36-fcba42f044be"}`
- **Códigos HTTP:** `200 OK`, `401 Unauthorized`, `403 Forbidden` (Anti-IDOR), `404 Not Found`.
- **Nombre del servicio:** Historial de operaciones exitosas del usuario autenticado y consulta de detalle.
- **URLs:** `POST /historial/consultar` y `POST /historial/detalle`
- **Método HTTP:** `POST`
- **Headers:** `Authorization: Bearer <jwt>`, `Content-Type: application/json`
- **Estructura JSON de entrada (`/historial/consultar`):**
  ```json
  {
    "estado": "EXITOSA",
    "pagina": 0,
    "elementosPorPagina": 10
  }
  ```
- **Estructura JSON de entrada (`/historial/detalle`):** `{"folio": "c56a4180-65aa-42ec-a945-5fd21dec0538"}`
- **Códigos HTTP:** `200 OK`, `401 Unauthorized`, `403 Forbidden` (Anti-IDOR), `404 Not Found`.

### 4.10. Registro de Cliente, Cuentas Bancarias y Catálogos Demográficos
- **URLs:**
  - `POST /clientes/agregar` (Público: registra cliente, cuenta bancaria y usuario con contraseña).
  - `POST /clientes/consultar` y `POST /clientes/buscar` (Autenticado).
  - `POST /cuentas/buscar` y `POST /cuentas/agregar` (Autenticado: apertura y listado de cuentas de 16 dígitos).
  - `POST /catalogos/genero/buscar`, `POST /catalogos/pais/buscar`, `POST /catalogos/estado-civil/buscar` (Públicos para el formulario de registro).

---

## 5. Despliegue, Variables de Entorno y DevOps

### 5.1. Configuración por Ambientes (`--dart-define`)
- **Desarrollo Local (Web / Windows):**
  ```powershell
  flutter run -d chrome --web-port 3000 --dart-define=API_BASE_URL=http://localhost:8080 --dart-define=APP_ENV=development --dart-define=GESTOPAGO_DISTRIBUIDOR_ID=83
  ```
- **Desarrollo en Emulador Android:**
  ```powershell
  flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080 --dart-define=GESTOPAGO_DISTRIBUIDOR_ID=83
  ```
- **Compilación de Producción (Web y APK Android con HTTPS obligatorio):**
  ```powershell
  flutter build web --release --dart-define=API_BASE_URL=https://tu-backend.onrender.com --dart-define=APP_ENV=production --dart-define=GESTOPAGO_DISTRIBUIDOR_ID=83
  flutter build apk --release --dart-define=API_BASE_URL=https://tu-backend.onrender.com --dart-define=APP_ENV=production --dart-define=GESTOPAGO_DISTRIBUIDOR_ID=83
  ```
- **Cambio de URL en Caliente sin Recompilar:** Desde el botón de servidor en la barra superior de la aplicación (`Configuración de Servidor Backend`), se puede cambiar dinámicamente la URL del backend y el ID de distribuidor durante las pruebas y demostración.
