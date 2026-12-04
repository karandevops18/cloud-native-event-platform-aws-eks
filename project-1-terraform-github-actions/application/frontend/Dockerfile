FROM nginx:alpine

COPY index.html /usr/share/nginx/html/
COPY style.css /usr/share/nginx/html/
COPY script.js /usr/share/nginx/html/

COPY nginx/default.conf.template /etc/nginx/templates/default.conf.template

ENV BACKEND_HOST=backend
ENV NGINX_ENVSUBST_FILTER=^BACKEND_HOST$

EXPOSE 80
