ARG BUILD_FROM
FROM ${BUILD_FROM}
RUN apk add --no-cache bash docker-cli curl tar jq patch
COPY patches /patches
COPY run.sh /run.sh
RUN chmod +x /run.sh
CMD ["/run.sh"]
