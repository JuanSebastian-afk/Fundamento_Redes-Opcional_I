FROM alpine:3.22
RUN apk add --no-cache iproute2 iputils dnsmasq curl openssl python3 tcpdump
COPY lab-udhcpc /usr/local/bin/lab-udhcpc
RUN chmod +x /usr/local/bin/lab-udhcpc
CMD ["tail", "-f", "/dev/null"]
