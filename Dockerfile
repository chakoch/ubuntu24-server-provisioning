FROM ubuntu:24.04

RUN apt-get update && apt-get install -y netcat-openbsd && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY files/listener.sh /app/listener.sh

RUN chmod +x /app/listener.sh

EXPOSE 2002

VOLUME /var/lib/myservice

ENTRYPOINT ["/app/listener.sh"]