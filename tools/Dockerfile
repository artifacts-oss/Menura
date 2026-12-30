# Menura build environment. Debian 12 instead of something newer because the glibc of the build
# system limits where the program runs; tools/package.sh checks which one ends up being required.
# The Blood compiler isn't included: tools/blood.sh mounts ~/.blood.
FROM debian:12
COPY install-deps.sh /tmp/install-deps.sh
RUN sh /tmp/install-deps.sh && rm -rf /var/lib/apt/lists/* /tmp/install-deps.sh
COPY install-packaging.sh /tmp/install-packaging.sh
RUN sh /tmp/install-packaging.sh && rm -rf /var/lib/apt/lists/* /tmp/install-packaging.sh
# Relative relocations need glibc 2.36, and what is built here has to run outside with older ones.
ENV BLOOD_CC=/usr/bin/clang-19 BLOOD_NO_RELR=1 MENURA_BUILD_CONTAINER=1
