FROM node:22-alpine AS build
WORKDIR /app
COPY package.json ./
RUN npm install
COPY . .
RUN npm run build

#Stage 2 : Prod

FROM nginxinc/nginx-unprivileged:alpine
USER root
RUN apk add --no-cache curl
COPY --from=build /app/dist /usr/share/nginx/html 
USER 101
<<<<<<< HEAD
EXPOSE 80
=======
EXPOSE 8080
>>>>>>> b233470 (Non-root user update)
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
  CMD curl -fsS http://localhost:8080/ || exit 1
CMD ["nginx", "-g", "daemon off;"]

