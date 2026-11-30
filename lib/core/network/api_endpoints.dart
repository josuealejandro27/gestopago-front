/// Configuración centralizada de todos los endpoints REST del backend (`prueba`).
/// Todos los endpoints de negocio utilizan el método POST enviando DTOs en el cuerpo JSON.
class ApiEndpoints {
  const ApiEndpoints._();

  // Módulo 1: Autenticación Spring Security + JWT y Sesiones Únicas
  static const String authLogin = '/auth/login';
  static const String authLogout = '/auth/logout';
  static const String authVerificarCorreo = '/auth/verificar-correo';
  static const String authVerificarCurp = '/auth/verificar-curp';
  static const String authVerificarRfc = '/auth/verificar-rfc';

  static const String sesionActiva = '/sesiones/activa';
  static const String sesionCerrar = '/sesiones/cerrar';
  static const String sesionCerrarRemota = '/sesiones/cerrar-remota';
  static const String sesionesActiva = sesionActiva;
  static const String sesionesCerrar = sesionCerrar;
  static const String sesionesCerrarRemota = sesionCerrarRemota;

  // Módulo 2: Segundo Factor de Autenticación (2FA: Google Authenticator TOTP + Correo Exclusivo Brevo)
  static const String otpGenerar = '/otp/generar';
  static const String otpValidar = '/otp/validar';

  // Módulo 3: Catálogo de Productos GestoPago (Caché MongoDB catalogo_productos_cache)
  static const String catalogoProductos = '/catalogo/productos';
  static const String gestopagoCatalogo = '/gestopago/catalogo';

  // Módulo 4: Procesamiento de Compras y Pagos GestoPago con Idempotencia
  static const String transaccionesPagar = '/transacciones/pagar';
  static const String transaccionesConsultar = '/transacciones/consultar';
  static const String transaccionesReenviarRecibo =
      '/transacciones/recibo/enviar-correo';

  // Módulo 5: Historial Paginado de Compras y Detalle Anti-IDOR
  static const String historialConsultar = '/historial/consultar';
  static const String historialDetalle = '/historial/detalle';

  // Módulo de Clientes, Cuentas Bancarias y Catálogos Demográficos
  static const String clientesAgregar = '/clientes/agregar';
  static const String clientesConsultar = '/clientes/consultar';
  static const String clientesBuscar = '/clientes/buscar';
  static const String clientesActualizar = '/clientes/actualizar';

  static const String cuentasBuscar = '/cuentas/buscar';
  static const String cuentasConsultar = '/cuentas/consultar';
  static const String cuentasAgregar = '/cuentas/agregar';
  static const String cuentasActualizar = '/cuentas/actualizar';
  static const String cuentasEliminar = '/cuentas/eliminar';

  static const String catalogoGeneroBuscar = '/catalogos/genero/buscar';
  static const String catalogoPaisBuscar = '/catalogos/pais/buscar';
  static const String catalogoNacionalidadBuscar =
      '/catalogos/nacionalidad/buscar';
  static const String catalogoEstadoCivilBuscar =
      '/catalogos/estado-civil/buscar';

  // Proxy público de Imágenes GestoPago (con CORS habilitado y caché en servidor)
  static String gestopagoLogo(int idServicio) => '/gestopago/logo/$idServicio';
  static String gestopagoReferencia(int idServicio) =>
      '/gestopago/referencia/$idServicio';
}
