# ==============================================================
# Etapa 1: Compilación de Flutter Web
# ==============================================================
FROM ghcr.io/cirruslabs/flutter:stable AS build

WORKDIR /app

# Copiar manifiesto y descargar dependencias
COPY pubspec.yaml ./
RUN flutter pub get

# Copiar código fuente
COPY . .

# Compilar para Web en modo release apuntando a Render
ARG API_BASE_URL=https://prueba-gestopago.onrender.com
RUN flutter build web --release --dart-define=API_BASE_URL=${API_BASE_URL}

RUN BUILD_V=$(date +%s) \
    && sed -i "s|flutter_bootstrap\.js|flutter_bootstrap.js?v=${BUILD_V}|g" build/web/index.html \
    && sed -i "s|\"main\.dart\.js\"|\"main.dart.js?v=${BUILD_V}\"|g" build/web/flutter_bootstrap.js

# ==============================================================
# Etapa 2: Servidor Web Nginx ligero y compatible con Railway
# ==============================================================
FROM nginx:alpine

# Copiar artefactos web generados
COPY --from=build /app/build/web /usr/share/nginx/html

# Plantilla de configuración con soporte para el puerto dinámico de Railway ($PORT)
COPY nginx.conf /etc/nginx/templates/default.conf.template

ENV PORT=80
EXPOSE 80

# Iniciar Nginx sustituyendo $PORT al vuelo
CMD ["sh", "-c", "envsubst '$PORT' < /etc/nginx/templates/default.conf.template > /etc/nginx/conf.d/default.conf && nginx -g 'daemon off;'"]
