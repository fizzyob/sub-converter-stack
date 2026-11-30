FROM node:22.18.0-alpine3.22 AS build
RUN apk add --no-cache git
WORKDIR /app
COPY package.json yarn.lock ./
RUN yarn install --frozen-lockfile
COPY . .
ARG VUE_APP_SUBCONVERTER_DEFAULT_BACKEND=https://backend.example.com
ARG VUE_APP_MYURLS_DEFAULT_BACKEND=https://short.example.com
ARG VUE_APP_CONFIG_UPLOAD_BACKEND=https://upload.example.com
ENV VUE_APP_SUBCONVERTER_DEFAULT_BACKEND=${VUE_APP_SUBCONVERTER_DEFAULT_BACKEND} \
    VUE_APP_MYURLS_DEFAULT_BACKEND=${VUE_APP_MYURLS_DEFAULT_BACKEND} \
    VUE_APP_CONFIG_UPLOAD_BACKEND=${VUE_APP_CONFIG_UPLOAD_BACKEND}
RUN yarn build
FROM nginx:1.27-alpine
COPY --from=build /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=5s CMD wget -q -O /dev/null http://127.0.0.1/ || exit 1
CMD ["nginx", "-g", "daemon off;"]
