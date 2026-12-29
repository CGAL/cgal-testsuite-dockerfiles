FROM archlinux:base-devel AS cgal-deps

# Install additional packages beyond the baseline.
# Install dependencies of the AUR (user repository) packages.
#   ipe: freetype2, gsl, libspiro, lua, poppler, python3, qtspell, zlib
# and clean up the package cache
RUN pacman-key --init && pacman --noconfirm -Syu archlinux-keyring && \
    pacman -Syu --noconfirm && pacman -S --needed --noconfirm \
              base-devel \
              patch \
              coreutils \
              git \
              lsb-release \
              boost \
              boost-libs \
              desktop-file-utils \
              eigen \
              glew glu mesa \
              gmp mpfr mpfi ntl \
              qt5-base qt5-script qt5-svg qt5-tools \
              qt6-base qt6-tools qt6-svg qt6-websockets qt6-declarative \
	          intel-tbb \
                  nlohmann-json \
                  coin-or-cbc coin-or-clp scip \
    && pacman -S --needed --noconfirm --asdeps \
                 freetype2 gsl libspiro lua poppler python3 qtspell zlib \
    && pacman -Scc --noconfirm

FROM cgal-deps AS aur-build

# create a group for building AUR (user contributed) packages from sources
# (not allowed as root for security reasons)
RUN groupadd -r makepkg && \
    useradd -u 10000 -g makepkg makepkg && \
    mkdir /tmp/makepkg && \
    chown -R makepkg:makepkg /tmp/makepkg && \
    mkdir /home/makepkg && \
    chown -R makepkg:makepkg /home/makepkg

# get and build AUR packages
USER 10000
WORKDIR /tmp/makepkg
RUN set -e; \
    for PKG in ipe esbtl; do \
        if curl -sSL -o "${PKG}.tar.gz" "https://aur.archlinux.org/cgit/aur.git/snapshot/${PKG}.tar.gz" && \
           tar xzf "${PKG}.tar.gz" && \
           rm "${PKG}.tar.gz" && \
           cd "${PKG}" && MAKEFLAGS="-j$(nproc)" makepkg --noconfirm; then \
               cd /tmp/makepkg; \
               mv "${PKG}"/*.pkg.tar.zst .; \
               rm -rf "${PKG}"; \
        else \
               echo "Failed to build required AUR package ${PKG}" >&2; \
               exit 1; \
        fi; \
        cd /tmp/makepkg; \
    done

FROM cgal-deps AS cgal-common

# Install the AUR packages without retaining their build directories or archives.
RUN --mount=type=bind,from=aur-build,source=/tmp/makepkg,target=/tmp/aur-packages \
    pacman -U --noconfirm /tmp/aur-packages/*.pkg.tar.zst && \
    pacman -Scc --noconfirm

# Install the latest CMake from GitHub's default branch.
RUN git clone --depth 1 https://github.com/Kitware/CMake.git \
    && cd ./CMake \
    && mkdir build \
    && cd build \
    && env CC=cc CXX=c++ ../bootstrap \
    && make -j"$(nproc)" \
    && make install \
    && cd ../.. \
    && rm -rf ./CMake

# OR-Tools
RUN git clone --depth 1 -b v9.15 https://github.com/google/or-tools.git /or-tools \
 && cmake -S /or-tools -B /or-tools/build -DCMAKE_BUILD_TYPE=Release \
          -DCMAKE_INSTALL_PREFIX=/usr/local/or-tools \
          -DBUILD_DEPS=OFF -DBUILD_absl=ON -DBUILD_re2=ON -DBUILD_Protobuf=ON \
          -DUSE_COINOR=ON -DUSE_HIGHS=OFF -DUSE_SCIP=ON \
          -DBUILD_FLATZINC=OFF -DBUILD_SAMPLES=OFF -DBUILD_EXAMPLES=OFF -DBUILD_TESTING=OFF \
 && cmake --build /or-tools/build --parallel "$(nproc)" \
 && cmake --install /or-tools/build \
 && rm -rf /or-tools
ENV ortools_ROOT=/usr/local/or-tools

RUN pacman -Syu --noconfirm --needed unzip wget && pacman -Scc --noconfirm

# Copy and run the script to install LAStools
COPY --from=root install_lastools.sh LAStools.patch /tmp/
RUN bash /tmp/install_lastools.sh

# The CMAKE_GENERATOR trick is used to pass a CMake variable to each CMake
# run by the testsuite.
#
ENV CGAL_TEST_PLATFORM="ArchLinux"

# Try to fix a strange bug with clang
# where make complains about files in /include:
#
#    Prerequisite '/include/c++/13.2.1/algorithm' of target 'test/AABB_tree_Demo/CMakeFiles/CGAL_Qt6_moc_and_resources.dir/CGAL_Qt6_moc_and_resources_autogen/mocs_compilation.cpp.o' does not exist.
RUN ln -s /usr/include /include
ENV CGAL_SUMMARY_NAME="ArchLinux-basedevel-Debug"
ENV INIT_FILE=/tmp/init.cmake
COPY init.cmake /tmp/init.cmake

FROM cgal-common AS cgal-base
ARG dockerfile_url
ARG image_tag
ENV DOCKERFILE_URL=$dockerfile_url
ENV IMAGE_TAG=$image_tag

FROM cgal-common AS cgal-toolbox
ARG dockerfile_url
ARG image_tag
ENV DOCKERFILE_URL=$dockerfile_url
ENV IMAGE_TAG=$image_tag

LABEL com.github.containers.toolbox="true" \
      name="cgal-toolbox" \
      usage="This image is meant to be used with the toolbox command"

COPY --from=root ArchLinux/toolbox-setup.sh /tmp/toolbox-setup.sh
RUN sh /tmp/toolbox-setup.sh && rm /tmp/toolbox-setup.sh
